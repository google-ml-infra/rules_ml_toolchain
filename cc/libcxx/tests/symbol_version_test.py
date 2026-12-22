# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
# ==============================================================================

"""Verifies ELF SONAME, RPATH, private symbol versioning, and libstdc++ coexistence."""

import ctypes
import os
import re
import subprocess
import sys
import unittest

# Itanium C++ ABI mangled prefixes for global operator new / operator delete:
#   _Znw* = operator new,    _Zna* = operator new[]
#   _Zdl* = operator delete, _Zda* = operator delete[]
OPERATOR_NEW_DELETE_RE = re.compile(r"^_Z(nw|na|dl|da)")

# Itanium C++ ABI mangled prefixes for libc++ / libc++abi runtime symbols
# (std::* functions/methods, vtables/VTTs/typeinfo, and __cxa_* exception ABI).
LIBCXX_SYMBOL_PREFIXES = (
    "_ZNSt",
    "_ZNKSt",
    "_ZTVNSt",
    "_ZTTNSt",
    "_ZTISt",
    "_ZSt",
    "__cxa_",
)
FORBIDDEN_NEEDED = {
    "libc++.so.1",
    "libc++abi.so.1",
    "libunwind.so.1",
    "libstdc++.so.6",
}


def _resolve_runfile(rlocation):
    runfiles_dir = os.environ.get("RUNFILES_DIR") or os.environ.get("TEST_SRCDIR")
    if runfiles_dir:
        candidate = os.path.join(runfiles_dir, rlocation)
        if os.path.exists(candidate):
            return candidate
    if os.path.exists(rlocation):
        return rlocation
    raise FileNotFoundError(f"Could not resolve runfile: {rlocation}")


def _readelf(*args):
    tool = _resolve_runfile(os.environ["READELF"])
    return subprocess.check_output([tool, *args], text=True)


def _dynamic_entries(path):
    out = _readelf("-d", "-W", path)
    needed = re.findall(r"\(NEEDED\)\s+Shared library:\s+\[([^\]]+)\]", out)
    sonames = re.findall(r"\(SONAME\)\s+Library soname:\s+\[([^\]]+)\]", out)
    flags_1 = re.findall(r"\(FLAGS_1\)\s+(?:Flags:\s+)?(.+)", out)
    rpaths = []
    for entry in re.findall(
        r"\((?:RUNPATH|RPATH)\)\s+Library (?:runpath|rpath):\s+\[([^\]]+)\]", out
    ):
        rpaths.extend(entry.split(":"))
    return needed, sonames, " ".join(flags_1), rpaths


def _dynsyms(path):
    out = _readelf("--dyn-syms", "-W", path)
    defined = []
    undefined = []
    for line in out.splitlines():
        parts = line.split()
        if len(parts) < 8 or not parts[0].endswith(":") or not parts[0][:-1].isdigit():
            continue
        sym_type, bind, vis, ndx, name = parts[3], parts[4], parts[5], parts[6], parts[7]
        if ndx == "UND":
            undefined.append((sym_type, bind, vis, name))
        else:
            defined.append((sym_type, bind, vis, name))
    return defined, undefined


class LibcxxSymbolVersionTest(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        llvm_version = os.environ["LLVM_VERSION"]
        cls.expected_soname = os.environ.get(
            "EXPECTED_LIBCXX_SONAME",
            f"libc++_hermetic.so.{llvm_version}",
        ).replace("{LLVM_VERSION}", llvm_version)
        cls.expected_version = os.environ.get(
            "EXPECTED_LIBCXX_SYMBOL_VERSION",
            f"LIBCXX_HERMETIC_{llvm_version}",
        ).replace("{LLVM_VERSION}", llvm_version)
        cls.libcxx_so = _resolve_runfile(os.environ["LIBCXX_SO"])
        cls.consumer_bin = _resolve_runfile(os.environ["CONSUMER_BIN"])
        cls.consumer_so = _resolve_runfile(os.environ["CONSUMER_SO"])

    def test_libcxx_shared_elf_metadata(self):
        self.assertEqual(os.path.basename(self.libcxx_so), self.expected_soname)
        needed, sonames, flags_1, _ = _dynamic_entries(self.libcxx_so)
        self.assertEqual(sonames, [self.expected_soname])
        self.assertIn("libgcc_s.so.1", needed)
        self.assertIn("libc.so.6", needed)
        self.assertEqual(set(needed) & FORBIDDEN_NEEDED, set())
        self.assertIn("NODELETE", flags_1)

        ver_out = _readelf("-V", "-W", self.libcxx_so)
        self.assertRegex(
            ver_out,
            rf"Name:\s+{re.escape(self.expected_version)}\b",
        )

    def test_libcxx_shared_symbol_versions(self):
        defined, _ = _dynsyms(self.libcxx_so)
        suffix = "@@" + self.expected_version
        versioned = {}
        unversioned = []
        wrong_version = []

        for _, bind, _, name in defined:
            if name.endswith(suffix):
                versioned[name[: -len(suffix)]] = bind
            elif "@" in name:
                wrong_version.append(name)
            else:
                unversioned.append((bind, name))

        self.assertEqual(wrong_version, [])
        self.assertEqual(
            unversioned,
            [],
            f"Unexpected unversioned symbols exported by {self.expected_soname}: {unversioned}",
        )
        self.assertIn("__cxa_throw", versioned)
        self.assertTrue(
            any(s.startswith("_ZNSt3__1") for s in versioned),
            "Expected versioned std::__1 symbols",
        )

        # Verify the four baseline operator new/delete overloads are exported
        # with the private version and WEAK binding (allowing unversioned
        # sanitizer/allocator overrides via glibc ld.so):
        # operator new(size_t), new[](size_t), delete(void*), delete[](void*).
        for required in ("_Znwm", "_Znam", "_ZdlPv", "_ZdaPv"):
            self.assertIn(required, versioned)
            self.assertEqual(
                versioned[required],
                "WEAK",
                f"Expected WEAK binding for {required}",
            )

    def _assert_consumer(self, path, require_undef_new_delete=False):
        needed, _, _, rpaths = _dynamic_entries(path)
        self.assertEqual(needed.count(self.expected_soname), 1, f"{path}: {needed}")
        self.assertEqual(set(needed) & FORBIDDEN_NEEDED, set())
        self.assertIn("$ORIGIN", rpaths, f"Expected $ORIGIN in RPATH/RUNPATH of {path}: {rpaths}")

        _, undefined = _dynsyms(path)
        suffix = "@" + self.expected_version
        cxa_or_std = []
        undef_new_delete = []
        for _, _, _, name in undefined:
            base = name.split("@", 1)[0]
            if OPERATOR_NEW_DELETE_RE.match(base):
                self.assertTrue(
                    name.endswith(suffix),
                    f"Expected {suffix} version on operator new/delete reference in {path}: {name}",
                )
                undef_new_delete.append(name)
            elif base.startswith(LIBCXX_SYMBOL_PREFIXES) or base == "__gxx_personality_v0":
                self.assertTrue(
                    name.endswith(suffix),
                    f"Expected {suffix} version on {name} in {path}",
                )
                cxa_or_std.append(name)

        self.assertTrue(cxa_or_std, f"Expected libc++/libc++abi refs in {path}")
        if require_undef_new_delete:
            self.assertTrue(
                undef_new_delete,
                f"Expected versioned operator new/delete refs in {path}",
            )

    def test_consumer_binary_and_shared_lib(self):
        self._assert_consumer(self.consumer_bin)
        self._assert_consumer(self.consumer_so, require_undef_new_delete=True)

    def test_dlopen_after_rtld_global_libstdcxx(self):
        # Python itself does not link libc++_hermetic.so.X, so loading
        # libstdc++.so.6 RTLD_GLOBAL first puts libstdc++ ahead in the global
        # symbol scope — exercising real-world wheel coexistence before dlopen.
        try:
            ctypes.CDLL("libstdc++.so.6", mode=ctypes.RTLD_GLOBAL)
        except OSError:
            pass
        lib = ctypes.CDLL(self.consumer_so)
        lib.throw_and_catch_runtime_error.restype = ctypes.c_int
        self.assertEqual(lib.throw_and_catch_runtime_error(), 0)


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0]])
