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

"""Repository rule exposing a system clang install as a hermetic-LLVM-compatible repo.

Detects a system clang (and its companion ar/ld/strip/clang++) the same way
local_clang_configure does, but renders a BUILD file with the same target
names as the hermetic `llvm` repo (cc/llvms/llvm_linux.BUILD.tpl), so a
toolchain can select() between @llvm_<platform> and @local_llvm_<platform>
with identical labels.

Usage in WORKSPACE/toolchain_deps:
    local_llvm_configure(
        name = "local_llvm_linux_x86_64",
        build_file_tpl = Label("//cc/llvms/local:local_llvm_linux.BUILD.tpl"),
    )
"""

load(
    "//cc/llvms/local:clang_detect.bzl",
    "find_clang",
    "get_clang_resource_dir",
    "get_clang_version",
)
load(
    "//common:common.bzl",
    "which",
)

def _dirname(path):
    return path.rsplit("/", 1)[0] if "/" in path else "."

def _basename(path):
    return path.rsplit("/", 1)[-1]

def _version_suffix(clang_basename):
    """clang-18 -> -18, clang -> ''."""
    if clang_basename.startswith("clang"):
        return clang_basename[len("clang"):]
    return ""

def _find_tool(repository_ctx, clang_dir, suffix, names, allow_missing = False):
    """Finds the first available tool among `names`.

    Prefers a binary colocated with the detected clang (matching its version
    suffix), then falls back to PATH lookups.
    """
    for name in names:
        if suffix:
            candidate = clang_dir + "/" + name + suffix
            if repository_ctx.path(candidate).exists:
                return candidate
        candidate = clang_dir + "/" + name
        if repository_ctx.path(candidate).exists:
            return candidate

    for name in names:
        if suffix:
            found = which(repository_ctx, name + suffix, allow_failure = True)
            if found:
                return found
        found = which(repository_ctx, name, allow_failure = True)
        if found:
            return found

    if allow_missing:
        return None

    fail((
        "Could not find any of {} next to the detected clang ({}) or on PATH. " +
        "Install the matching LLVM/binutils tools, or set CLANG_COMPILER_PATH " +
        "to a full LLVM installation."
    ).format(names, clang_dir))

def _find_libcxx_include(repository_ctx, llvm_root):
    for candidate in [llvm_root + "/include/c++/v1", "/usr/include/c++/v1"]:
        if repository_ctx.path(candidate).exists:
            return candidate
    return None

def _find_libcxx_lib_dir(repository_ctx, llvm_root):
    """Best-effort search for a directory containing libc++.so.

    System clang installs vary widely in layout (distro package vs. upstream
    LLVM tarball), so this only tries the most common locations and leaves
    std_libs empty if none match - same idiom as the hermetic LLVM18 BUILD
    leaving Fortran targets empty.
    """
    for candidate in [
        llvm_root + "/lib",
        "/usr/lib/x86_64-linux-gnu",
        "/usr/lib",
    ]:
        if repository_ctx.path(candidate + "/libc++.so").exists:
            return candidate
    return None

def _local_llvm_configure_impl(repository_ctx):
    clang_path = find_clang(repository_ctx)
    if not clang_path:
        fail(
            "local_llvm_configure could not find a system clang. Set " +
            "CLANG_COMPILER_PATH to an absolute path or a PATH-resolvable " +
            "binary name.",
        )

    clang_dir = _dirname(clang_path)
    suffix = _version_suffix(_basename(clang_path))

    clang_pp = _find_tool(repository_ctx, clang_dir, suffix, ["clang++"])
    ar = _find_tool(repository_ctx, clang_dir, suffix, ["llvm-ar", "ar"])

    # ld must be lld specifically (not a GNU-ld fallback): the hermetic sysroot's
    # glibc stub .so files are GNU-ld-style linker scripts with absolute paths
    # that only lld resolves correctly against a --sysroot it doesn't recognize
    # as "the real root" - GNU ld instead looks for those paths on the host
    # filesystem and fails to find them.
    ld = _find_tool(repository_ctx, clang_dir, suffix, ["ld.lld", "lld"])
    strip = _find_tool(repository_ctx, clang_dir, suffix, ["llvm-strip", "strip"])

    repository_ctx.symlink(clang_path, "bin/clang")
    repository_ctx.symlink(clang_pp, "bin/clang++")
    repository_ctx.symlink(ar, "bin/ar")
    repository_ctx.symlink(ld, "bin/ld")
    repository_ctx.symlink(strip, "bin/strip")

    resource_dir = get_clang_resource_dir(repository_ctx, clang_path)
    if resource_dir:
        repository_ctx.symlink(resource_dir, "clang_resource")

    llvm_root = clang_dir[:-len("/bin")] if clang_dir.endswith("/bin") else clang_dir
    libcxx_include = _find_libcxx_include(repository_ctx, llvm_root)
    if libcxx_include:
        repository_ctx.symlink(libcxx_include, "libcxx_include")

    libcxx_lib_dir = _find_libcxx_lib_dir(repository_ctx, llvm_root)
    if libcxx_lib_dir:
        repository_ctx.symlink(libcxx_lib_dir, "libcxx_lib")

    version = get_clang_version(repository_ctx, clang_path)
    major_version = version.split(".")[0] if version else "unknown"
    repository_ctx.file(
        "version.bzl",
        "VERSION = \"{}\"".format(major_version),
    )

    repository_ctx.template(
        "BUILD",
        repository_ctx.attr.build_file_tpl,
        {
            "%{clang_path}": clang_path,
            "%{clang_version}": version or "unknown",
        },
    )

local_llvm_configure = repository_rule(
    implementation = _local_llvm_configure_impl,
    environ = [
        "CLANG_COMPILER_PATH",
        "PATH",
    ],
    local = True,
    attrs = {
        "build_file_tpl": attr.label(mandatory = True),
    },
)
