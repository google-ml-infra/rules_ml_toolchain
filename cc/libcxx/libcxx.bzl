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

"""Rules for building and exposing a combined hermetic libc++/libc++abi shared library."""

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")
load(
    "//third_party/rules_cc_toolchain/features:cc_toolchain_import.bzl",
    "CcToolchainImportInfo",
    "CompilationContextInfo",
    "LinkingContextInfo",
)

_CC_RUNTIMES_TOOLCHAIN_TYPE = "@bazel_tools//tools/cpp:cc_runtimes_toolchain_type"

def _symlink(ctx, path, target):
    out = ctx.actions.declare_file(path)
    ctx.actions.symlink(output = out, target_file = target)
    return out

def _linking_context(dynamic = [], static = [], additional = []):
    return LinkingContextInfo(
        dynamic_libraries = depset(dynamic),
        static_libraries = depset(static),
        runtime_paths = depset(),
        additional_libs = depset(additional),
    )

# Generates an ELF linker version script that tags every exported symbol with
# `symbol_version` (e.g. LIBCXX_HERMETIC_22) EXCEPT global `operator new` and
# `operator delete`.
#
# Why `operator new` and `operator delete` must stay unversioned:
#   Sanitizers (ASan/TSan) and custom allocators (TCMalloc, jemalloc, user
#   overrides) define unversioned global `operator new`/`delete` symbols. On
#   Linux, the dynamic linker (`ld.so`) matches both symbol name and version,
#   so if our library tagged them with a custom version, `ld.so` would bypass
#   the sanitizer/allocator overrides and call our library's default allocator.
#
# Why `_Znw*`, `_Zna*`, `_Zdl*`, and `_Zda*` match `operator new`/`delete`:
#   On Linux, C++ compilers mangle names using the Itanium C++ ABI, where every
#   C++ symbol starts with `_Z` followed by a fixed two-letter code for global
#   operators:
#     - `_Znw*` -> `operator new(...)`      (e.g. `_Znwm` = `operator new(size_t)`)
#     - `_Zna*` -> `operator new[](...)`    (e.g. `_Znam` = `operator new[](size_t)`)
#     - `_Zdl*` -> `operator delete(...)`   (e.g. `_ZdlPv` = `operator delete(void*)`)
#     - `_Zda*` -> `operator delete[](...)` (e.g. `_ZdaPv` = `operator delete[](void*)`)
#   Regular C++ symbols cannot match these prefixes because after `_Z`,
#   namespaces/classes use uppercase `N`, `std::` uses uppercase `S`, RTTI and
#   vtables use uppercase `T`, and top-level names start with a length digit
#   (e.g. `_Z3foo`).
#
# Why the glob patterns below are written as negative character classes:
#   `ld.lld` version scripts have no "match everything except X" syntax, and
#   forbid combining a named version block (`MYVER { ... };`) with an
#   unversioned block (`{ global: ...; };`). Putting `new`/`delete` under
#   `local:` would hide them completely instead of exporting them. However, any
#   symbol that matches NO pattern (when there is no `local: *;`) stays exported
#   as an unversioned global symbol. So we match the exact complement of
#   `_Znw*`/`_Zna*`/`_Zdl*`/`_Zda*` one character position at a time:
#     - `[!_]*`    : anything not starting with `_`
#     - `_[!Z]*`   : starts with `_`, 2nd char is not `Z` (e.g. `__cxa_throw`)
#     - `_Z[!nd]*` : starts with `_Z`, 3rd char is not `n` or `d` (e.g. `_ZNSt3__1...`)
#     - `_Zn[!wa]*`: starts with `_Zn`, 4th char is not `w` or `a`
#     - `_Zd[!la]*`: starts with `_Zd`, 4th char is not `l` or `a`
#   `cc/libcxx/tests/symbol_version_test.py` checks the resulting `.so` to
#   verify that only `operator new`/`delete` remain unversioned.
def _write_version_script(ctx, soname, symbol_version):
    version_script = ctx.actions.declare_file(ctx.label.name + "/libc++_hermetic.lds")
    ctx.actions.write(
        output = version_script,
        content = """# Auto-generated linker version script for {soname}.
{version} {{
  global:
    [!_]*;
    _[!Z]*;
    _Z[!nd]*;
    _Zn[!wa]*;
    _Zd[!la]*;
}};
""".format(soname = soname, version = symbol_version),
    )
    return version_script

def _build_link_args(
        ctx,
        soname,
        version_script,
        libcxx_a,
        libcxxabi_a,
        builtins_files,
        sys_lib_dirs,
        so_versioned):
    args = ctx.actions.args()
    args.add_all([
        "--target=" + ctx.attr.target,
        "--sysroot=" + ctx.attr.sysroot.label.workspace_root,
        "-fuse-ld=lld",
        "--ld-path=" + ctx.file.ld.path,
        "-shared",
        "-nostdlib",
        # Fail at link time if any symbol is unresolved (e.g. a glibc symbol
        # missing from the target sysroot) instead of failing later at runtime.
        "-Wl,-z,defs",
        # Mark relocation tables read-only after dynamic loading (RELRO) to
        # harden against memory-corruption overwrites.
        "-Wl,-z,relro",
        # Mark the stack non-executable even if an input archive object omits
        # stack-permission metadata.
        "-Wl,-z,noexecstack",
        # Prevent dlclose() from unloading this library once loaded. Because we
        # link with -nostdlib (without C runtime startup/teardown objects),
        # static destructors registered via __cxa_atexit stay alive until
        # process exit and would crash if the library were unmapped earlier.
        "-Wl,-z,nodelete",
        # Only record shared-library dependencies (e.g. -lm, -ldl, -lpthread)
        # that are actually referenced by libc++/libc++abi.
        "-Wl,--as-needed",
        # Omit the linker build-id note for deterministic, reproducible outputs.
        "-Wl,--build-id=none",
        "-Wl,-soname," + soname,
        "-Wl,--version-script," + version_script.path,
        # Keep compiler-rt helper symbols private instead of re-exporting them.
        "-Wl,--exclude-libs," + ":".join([f.basename for f in builtins_files]),
        "-Wl,--whole-archive",
        libcxx_a.path,
        libcxxabi_a.path,
        "-Wl,--no-whole-archive",
    ])
    args.add_all(builtins_files)
    args.add_all(sys_lib_dirs, format_each = "-L%s")
    args.add_all(["-lgcc_s", "-lpthread", "-lm", "-ldl", "-lc", "-o", so_versioned.path])
    return args

def _hermetic_libcxx_so_impl(ctx):
    llvm_version = ctx.attr.llvm_version
    symbol_version = ctx.attr.symbol_version[BuildSettingInfo].value.replace("{LLVM_VERSION}", llvm_version)
    soname = ctx.attr.soname[BuildSettingInfo].value.replace("{LLVM_VERSION}", llvm_version)
    so_idx = soname.find(".so")
    unversioned_name = soname[:so_idx + 3] if so_idx >= 0 else soname

    std_libs = {
        f.basename: f
        for f in ctx.attr.std_libs[CcToolchainImportInfo].linking_context.static_libraries.to_list()
    }
    libcxx_a, libcxxabi_a = std_libs["libc++.a"], std_libs["libc++abi.a"]

    builtins_files = ctx.attr.libclang_rt[CcToolchainImportInfo].linking_context.static_libraries.to_list()
    sys_ctx = ctx.attr.sys_libs[CcToolchainImportInfo].linking_context
    sys_lib_dirs = {
        f.dirname: None
        for f in (
            sys_ctx.dynamic_libraries.to_list() +
            sys_ctx.static_libraries.to_list() +
            sys_ctx.additional_libs.to_list()
        )
    }.keys()

    version_script = _write_version_script(ctx, soname, symbol_version)
    so_versioned = ctx.actions.declare_file(ctx.label.name + "/" + soname)

    ctx.actions.run(
        executable = ctx.file.clangxx,
        arguments = [_build_link_args(
            ctx,
            soname,
            version_script,
            libcxx_a,
            libcxxabi_a,
            builtins_files,
            sys_lib_dirs,
            so_versioned,
        )],
        inputs = depset(
            direct = [version_script, libcxx_a, libcxxabi_a] + builtins_files,
            transitive = [ctx.attr.sys_libs[DefaultInfo].files],
        ),
        tools = [ctx.file.ld] + ctx.files.distro_libs,
        outputs = [so_versioned],
        mnemonic = "LinkVersionedLibcxx",
        progress_message = "Linking {} with symbol version {}".format(soname, symbol_version),
    )

    # Build-time host tools (e.g. protoc) run directly inside action sandboxes
    # without shared runtime libraries, so keep them statically linked against
    # libc++.a and libc++abi.a in an isolated directory with no .so files.
    if ctx.configuration.is_tool_configuration():
        exec_libs = [_symlink(ctx, ctx.label.name + "_exec/" + f.basename, f) for f in (libcxx_a, libcxxabi_a)]
        linking_context = _linking_context(static = exec_libs)
    else:
        # Expose an unversioned `.so` symlink for `-l<name>` linking when `soname`
        # has a version suffix, and stage `so_versioned` via `additional_libs`.
        if unversioned_name != soname:
            so_link = _symlink(ctx, ctx.label.name + "/" + unversioned_name, so_versioned)
            additional_libs = [so_versioned]
        else:
            so_link = so_versioned
            additional_libs = []

        # Also provide libc++.so / libc++abi.so symlinks so any explicit -lc++
        # or -lc++abi linker flag resolves to this library and records its
        # custom SONAME as a shared library dependency.
        additional_libs.extend([
            _symlink(ctx, ctx.label.name + "/" + name, so_versioned)
            for name in ("libc++.so", "libc++abi.so")
            if name not in (unversioned_name, soname)
        ])
        linking_context = _linking_context(dynamic = [so_link], additional = additional_libs)

    return [
        # DefaultInfo exposes only the versioned SONAME shared object for
        # runtime_libs and wheel packaging without duplicate linker symlinks.
        DefaultInfo(files = depset([so_versioned])),
        CcToolchainImportInfo(
            compilation_context = CompilationContextInfo(
                headers = depset(),
                injected_headers = depset(),
                includes = depset(),
                frameworks = depset(),
            ),
            linking_context = linking_context,
        ),
    ]

hermetic_libcxx_so = rule(
    implementation = _hermetic_libcxx_so_impl,
    attrs = {
        "clangxx": attr.label(mandatory = True, allow_single_file = True),
        "ld": attr.label(mandatory = True, allow_single_file = True),
        "distro_libs": attr.label(mandatory = True, allow_files = True),
        "std_libs": attr.label(mandatory = True, providers = [CcToolchainImportInfo]),
        "libclang_rt": attr.label(mandatory = True, providers = [CcToolchainImportInfo]),
        "sysroot": attr.label(mandatory = True),
        "sys_libs": attr.label(mandatory = True, providers = [CcToolchainImportInfo]),
        "target": attr.string(mandatory = True),
        "llvm_version": attr.string(mandatory = True),
        "soname": attr.label(default = Label("//common:libcxx_soname"), providers = [BuildSettingInfo]),
        "symbol_version": attr.label(default = Label("//common:libcxx_symbol_version"), providers = [BuildSettingInfo]),
    },
    provides = [DefaultInfo, CcToolchainImportInfo],
    doc = """Relinks static libc++.a and libc++abi.a into a single shared library with a
private ELF symbol version and custom SONAME (keep global operator new/delete unversioned so ld.so
can bind them to unversioned overrides from sanitizers and custom allocators).

Caveat: upstream LLVM's prebuilt archives are built on a newer host glibc than
older sysroots (e.g. glibc 2.27). If a future LLVM release references newer
glibc symbols, linking fails via -Wl,-z,defs and requires a newer sysroot or
building libc++/libc++abi from source against the target sysroot.
""",
)

def _libcxx_shared_runtime_impl(ctx):
    runtimes_toolchain = ctx.toolchains[_CC_RUNTIMES_TOOLCHAIN_TYPE]
    files = getattr(runtimes_toolchain, "shared_lib", depset()) if runtimes_toolchain else depset()
    return [DefaultInfo(files = files, runfiles = ctx.runfiles(transitive_files = files))]

libcxx_shared_runtime = rule(
    implementation = _libcxx_shared_runtime_impl,
    toolchains = [config_common.toolchain_type(_CC_RUNTIMES_TOOLCHAIN_TYPE, mandatory = False)],
    doc = "Exposes the active C++ runtimes toolchain's shared libc++ library (empty when not linking dynamically).",
)
