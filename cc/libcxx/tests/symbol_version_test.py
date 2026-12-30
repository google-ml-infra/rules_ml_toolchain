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
import unittest

FORBIDDEN_NEEDED = {
    "libc++.so.1",
    "libc++abi.so.1",
    "libunwind.so.1",
    "libstdc++.so.6",
}


def _resolve_runfile(rlocation):
    root = os.environ.get("RUNFILES_DIR") or os.environ.get("TEST_SRCDIR")
    path = os.path.join(root, rlocation) if root else rlocation
    if os.path.exists(path):
        return path
    raise FileNotFoundError(f"Could not resolve runfile: {rlocation}")


def _readelf(*args):
    return subprocess.check_output(
        [_resolve_runfile(os.environ["READELF"]), *args], text=True
    )


def _dynamic_entries(path):
    out = _readelf("-d", "-W", path)
    needed = re.findall(r"\(NEEDED\)\s+Shared library:\s+\[([^\]]+)\]", out)
    sonames = re.findall(r"\(SONAME\)\s+Library soname:\s+\[([^\]]+)\]", out)
    flags_1 = " ".join(re.findall(r"\(FLAGS_1\)\s+(.+)", out))
    rpaths = [
        p
        for entry in re.findall(
            r"\((?:RUNPATH|RPATH)\)\s+Library (?:runpath|rpath):\s+\[([^\]]+)\]",
            out,
        )
        for p in entry.split(":")
    ]
    return needed, sonames, flags_1, rpaths


def _dynsyms(path):
    defined, undefined = [], []
    for line in _readelf("--dyn-syms", "-W", path).splitlines():
        parts = line.split()
        if len(parts) >= 8 and parts[0].endswith(":") and parts[0][:-1].isdigit():
            (undefined if parts[6] == "UND" else defined).append(parts[7])
    return defined, undefined


class LibcxxSymbolVersionTest(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        llvm_ver = os.environ["LLVM_VERSION"]
        cls.expected_soname = os.environ.get(
            "EXPECTED_LIBCXX_SONAME", f"libc++_hermetic.so.{llvm_ver}"
        )
        cls.expected_version = os.environ.get(
            "EXPECTED_LIBCXX_SYMBOL_VERSION", f"LIBCXX_HERMETIC_{llvm_ver}"
        )
        cls.libcxx_so = _resolve_runfile(os.environ["LIBCXX_SO"])
        cls.consumer_bin = _resolve_runfile(os.environ["CONSUMER_BIN"])
        cls.consumer_so = _resolve_runfile(os.environ["CONSUMER_SO"])
        cls.libcxx_defined, _ = _dynsyms(cls.libcxx_so)
        cls.libcxx_exports = {name.split("@", 1)[0] for name in cls.libcxx_defined}

    def test_libcxx_shared_elf_metadata(self):
        """Checks the relinked libc++ DSO filename, SONAME, deps, and NODELETE flag.

        Verifies that the shared library matches the configured SONAME, links
        against libgcc_s.so.1 and libc.so.6 without pulling in any system C++
        runtime (libstdc++, libc++, libc++abi, libunwind), and sets NODELETE so
        dlclose() cannot unmap it prematurely.
        """
        self.assertEqual(os.path.basename(self.libcxx_so), self.expected_soname)
        needed, sonames, flags_1, _ = _dynamic_entries(self.libcxx_so)
        self.assertEqual(sonames, [self.expected_soname])
        self.assertIn("libgcc_s.so.1", needed)
        self.assertIn("libc.so.6", needed)
        self.assertEqual(set(needed) & FORBIDDEN_NEEDED, set())
        self.assertIn("NODELETE", flags_1)

    def test_libcxx_shared_symbol_versions(self):
        """Checks that every exported symbol carries the private ELF symbol version.

        Verifies that no symbol is exported unversioned or with a mismatched
        version, and that both libc++abi (__cxa_throw) and libc++ (std::__1)
        symbols are present in the combined library.
        """
        suffix = "@@" + self.expected_version
        bad = [n for n in self.libcxx_defined if not n.endswith(suffix)]
        self.assertEqual(bad, [], f"Expected all exports tagged {suffix}: {bad}")
        # Sanity-check that both combined archives actually exported symbols:
        # __cxa_throw from libc++abi.a and std::__1::* (_ZNSt3__1*) from libc++.a.
        self.assertIn("__cxa_throw", self.libcxx_exports)
        self.assertTrue(
            any(s.startswith("_ZNSt3__1") for s in self.libcxx_exports),
            "Expected std::__1 symbols",
        )

    def test_consumer_binary_and_shared_lib(self):
        """Checks linking metadata of both an executable and a shared-library consumer.

        Verifies that runtime_test (executable) and test_dso.so (shared library)
        each depend on the configured hermetic libc++ SONAME, have no forbidden
        system C++ runtime dependencies, include $ORIGIN in RPATH/RUNPATH, and
        bind all undefined libc++/libc++abi references to the private symbol
        version.
        """
        suffix = "@" + self.expected_version
        for path in (self.consumer_bin, self.consumer_so):
            needed, _, _, rpaths = _dynamic_entries(path)
            self.assertEqual(needed.count(self.expected_soname), 1, f"{path}: {needed}")
            self.assertEqual(set(needed) & FORBIDDEN_NEEDED, set())
            self.assertIn("$ORIGIN", rpaths, f"{path}: {rpaths}")

            _, undefined = _dynsyms(path)
            refs = [n for n in undefined if n.split("@", 1)[0] in self.libcxx_exports]
            self.assertTrue(refs, f"Expected libc++/libc++abi refs in {path}")
            bad = [n for n in refs if not n.endswith(suffix)]
            self.assertEqual(bad, [], f"Expected {suffix} on all refs in {path}: {bad}")

    def test_dlopen_after_rtld_global_libstdcxx(self):
        """Checks runtime coexistence when libstdc++.so.6 is loaded globally first.

        Loads system libstdc++.so.6 with RTLD_GLOBAL (mimicking a process or
        Python wheel that loaded libstdc++ ahead of our library), then dlopens
        test_dso.so and throws/catches std::runtime_error to verify private
        symbol versioning prevents C++ ABI collisions.
        """
        try:
            ctypes.CDLL("libstdc++.so.6", mode=ctypes.RTLD_GLOBAL)
        except OSError:
            pass
        lib = ctypes.CDLL(self.consumer_so)
        lib.throw_and_catch_runtime_error.restype = ctypes.c_int
        self.assertEqual(lib.throw_and_catch_runtime_error(), 0)


if __name__ == "__main__":
    unittest.main()
