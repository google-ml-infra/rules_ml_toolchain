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

"""Rules for building a combined libc++/libc++abi shared library with a private ELF symbol version."""

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")
load("@bazel_tools//tools/cpp:toolchain_utils.bzl", "find_cpp_toolchain", "use_cpp_toolchain")
load("@rules_cc//cc:defs.bzl", "CcInfo", "cc_common")
load(
    "//third_party/rules_cc_toolchain/features:cc_toolchain_import.bzl",
    "CcToolchainImportInfo",
    "CompilationContextInfo",
    "LinkingContextInfo",
)

_FORBIDDEN_UNVERSIONED_SONAMES = (
    "libc++.so",
    "libc++abi.so",
    "libstdc++.so",
    "libunwind.so",
)

def _is_ascii_letter(ch):
    return (ch >= "A" and ch <= "Z") or (ch >= "a" and ch <= "z")

def _is_ascii_digit(ch):
    return ch >= "0" and ch <= "9"

def _is_valid_soname_char(ch):
    return (
        _is_ascii_letter(ch) or
        _is_ascii_digit(ch) or
        ch == "_" or
        ch == "-" or
        ch == "." or
        ch == "+"
    )

def _validate_symbol_version(version):
    if not version:
        fail(
            "libcxx_symbol_version must be a non-empty ELF symbol version identifier " +
            "(e.g. LIBCXX_HERMETIC_1).",
        )
    if not (_is_ascii_letter(version[0]) or version[0] == "_"):
        fail(
            "Invalid libcxx_symbol_version '{}': must start with an ASCII letter or '_'.".format(
                version,
            ),
        )
    for i in range(len(version)):
        ch = version[i]
        if not (_is_ascii_letter(ch) or _is_ascii_digit(ch) or ch == "_" or ch == "."):
            fail(
                "Invalid libcxx_symbol_version '{}': only ASCII letters, digits, '_', and '.' are allowed.".format(
                    version,
                ),
            )

def _unversioned_soname(soname):
    if not soname:
        fail(
            "libcxx_soname must be a non-empty ELF SONAME " +
            "(e.g. libc++_hermetic.so.1).",
        )
    if ".." in soname:
        fail("Invalid libcxx_soname '{}': '..' is not allowed.".format(soname))
    for i in range(len(soname)):
        if not _is_valid_soname_char(soname[i]):
            fail(
                "Invalid libcxx_soname '{}': only ASCII letters, digits, '_', '-', '.', and '+' are allowed.".format(
                    soname,
                ),
            )
    idx = soname.find(".so")
    if not soname.startswith("lib") or idx <= 3:
        fail(
            "Invalid libcxx_soname '{}': expected format 'lib<name>.so[.<version>]'.".format(
                soname,
            ),
        )
    suffix = soname[idx + 3:]
    if suffix and (not suffix.startswith(".") or len(suffix) < 2 or suffix.endswith(".")):
        fail(
            "Invalid libcxx_soname '{}': expected format 'lib<name>.so[.<version>]'.".format(
                soname,
            ),
        )
    unversioned = soname[:idx + 3]
    if unversioned in _FORBIDDEN_UNVERSIONED_SONAMES:
        fail(
            "Invalid libcxx_soname '{}': standard C++ runtime SONAMEs ({}) are disallowed to avoid colliding with system libraries.".format(
                soname,
                ", ".join(_FORBIDDEN_UNVERSIONED_SONAMES),
            ),
        )
    return unversioned

def _unique_dirnames(files):
    seen = {}
    dirs = []
    for f in files:
        if f.dirname not in seen:
            seen[f.dirname] = True
            dirs.append(f.dirname)
    return dirs

# ELF version scripts do not allow mixing an anonymous `{ global: ...; };`
# block with a named version node in ld.lld. Any symbol left unmatched (with
# no `local: *;`) stays an unversioned global symbol (VER_NDX_GLOBAL).
# These wildcard patterns match every symbol except Itanium ABI replaceable
# global operator new / operator delete overloads (_Znw*, _Zna*, _Zdl*, _Zda*),
# preserving ASan/TSan and custom allocator interposition.
def _write_version_script(ctx, soname, symbol_version):
    version_script = ctx.actions.declare_file(ctx.label.name + "/libc++_hermetic.lds")
    version_script_content = """# Auto-generated linker version script for {soname}.
# Assigns private symbol version {version} to all exported symbols except
# replaceable global operator new/delete overloads (_Znw*, _Zna*, _Zdl*, _Zda*),
# which remain unversioned global symbols for sanitizer/allocator interposition.
{version} {{
  global:
    [!_]*;
    _[!Z]*;
    _Z[!nd]*;
    _Zn[!wa]*;
    _Zd[!la]*;
}};
""".format(soname = soname, version = symbol_version)
    ctx.actions.write(
        output = version_script,
        content = version_script_content,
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
    exclude_libs = [f.basename for f in builtins_files] + ["libgcc.a", "libgcc_eh.a"]

    args = ctx.actions.args()
    args.add("--target=" + ctx.attr.target)
    args.add("--sysroot=" + ctx.attr.sysroot.label.workspace_root)
    args.add("-fuse-ld=lld")
    args.add("--ld-path=" + ctx.file.ld.path)
    args.add("-shared")
    args.add("-nostdlib")
    args.add("-nodefaultlibs")
    args.add("-Wl,-z,defs")
    args.add("-Wl,-z,relro")
    args.add("-Wl,-z,noexecstack")

    # Linked without crtbeginS.o/crtendS.o, so prevent dlclose() from unmapping
    # the runtime while __cxa_atexit handlers remain registered.
    args.add("-Wl,-z,nodelete")
    args.add("-Wl,--as-needed")
    args.add("-Wl,--build-id=none")
    args.add("-Wl,-soname," + soname)
    args.add("-Wl,--version-script," + version_script.path)
    args.add("-Wl,--exclude-libs," + ":".join(exclude_libs))
    args.add("-Wl,--whole-archive")
    args.add(libcxx_a.path)
    args.add(libcxxabi_a.path)
    args.add("-Wl,--no-whole-archive")
    for f in builtins_files:
        args.add(f.path)
    for d in sys_lib_dirs:
        args.add("-L" + d)
    args.add("-lgcc_s")
    args.add("-lpthread")
    args.add("-lm")
    args.add("-ldl")
    args.add("-lc")
    args.add("-o", so_versioned.path)
    return args

def _hermetic_libcxx_so_impl(ctx):
    llvm_version = ctx.attr.llvm_version
    symbol_version = ctx.attr.symbol_version[BuildSettingInfo].value.replace(
        "{LLVM_VERSION}",
        llvm_version,
    )
    _validate_symbol_version(symbol_version)

    soname = ctx.attr.soname[BuildSettingInfo].value.replace(
        "{LLVM_VERSION}",
        llvm_version,
    )
    unversioned_name = _unversioned_soname(soname)

    std_static_libs = ctx.attr.std_libs[CcToolchainImportInfo].linking_context.static_libraries.to_list()
    libcxx_a = None
    libcxxabi_a = None
    for f in std_static_libs:
        if f.basename == "libc++.a":
            libcxx_a = f
        elif f.basename == "libc++abi.a":
            libcxxabi_a = f
    if not libcxx_a or not libcxxabi_a:
        fail(
            "Expected both libc++.a and libc++abi.a in std_libs ({}), found: {}".format(
                ctx.attr.std_libs.label,
                [f.basename for f in std_static_libs],
            ),
        )

    builtins_files = ctx.attr.libclang_rt[CcToolchainImportInfo].linking_context.static_libraries.to_list()
    sys_linking_ctx = ctx.attr.sys_libs[CcToolchainImportInfo].linking_context
    sys_lib_dirs = _unique_dirnames(
        sys_linking_ctx.dynamic_libraries.to_list() +
        sys_linking_ctx.static_libraries.to_list() +
        sys_linking_ctx.additional_libs.to_list(),
    )

    version_script = _write_version_script(ctx, soname, symbol_version)

    so_versioned = ctx.actions.declare_file(ctx.label.name + "/" + soname)

    args = _build_link_args(
        ctx = ctx,
        soname = soname,
        version_script = version_script,
        libcxx_a = libcxx_a,
        libcxxabi_a = libcxxabi_a,
        builtins_files = builtins_files,
        sys_lib_dirs = sys_lib_dirs,
        so_versioned = so_versioned,
    )

    ctx.actions.run(
        executable = ctx.file.clangxx,
        arguments = [args],
        inputs = depset(
            direct = [version_script, libcxx_a, libcxxabi_a] + builtins_files,
            transitive = [ctx.attr.sys_libs[DefaultInfo].files],
        ),
        tools = [ctx.file.ld] + ctx.files.distro_libs,
        outputs = [so_versioned],
        mnemonic = "LinkVersionedLibcxx",
        progress_message = "Linking {} with symbol version {}".format(soname, symbol_version),
    )

    # Bazel executes tool (exec-configuration) binaries such as protoc directly
    # inside action sandboxes with linkstatic=True, where cc_runtimes_toolchain
    # returns empty runtimes. Symlink only the static archives into an isolated
    # directory (without any .so files) so exec tools remain self-contained,
    # while still exposing so_versioned via DefaultInfo.
    if ctx.configuration.is_tool_configuration():
        exec_libcxx_a = ctx.actions.declare_file(ctx.label.name + "_exec/libc++.a")
        exec_libcxxabi_a = ctx.actions.declare_file(ctx.label.name + "_exec/libc++abi.a")
        ctx.actions.symlink(output = exec_libcxx_a, target_file = libcxx_a)
        ctx.actions.symlink(output = exec_libcxxabi_a, target_file = libcxxabi_a)
        return [
            DefaultInfo(files = depset([so_versioned])),
            OutputGroupInfo(
                linker_files = depset([exec_libcxx_a, exec_libcxxabi_a]),
                shared_lib = depset([so_versioned]),
                version_script = depset([version_script]),
            ),
            CcToolchainImportInfo(
                compilation_context = CompilationContextInfo(
                    headers = depset(),
                    injected_headers = depset(),
                    includes = depset(),
                    frameworks = depset(),
                ),
                linking_context = LinkingContextInfo(
                    dynamic_libraries = depset(),
                    static_libraries = depset([exec_libcxx_a, exec_libcxxabi_a]),
                    runtime_paths = depset(),
                    additional_libs = depset(),
                ),
            ),
        ]

    additional_libs = []
    if unversioned_name != soname:
        so_link = ctx.actions.declare_file(ctx.label.name + "/" + unversioned_name)
        ctx.actions.symlink(output = so_link, target_file = so_versioned)
        additional_libs.append(so_versioned)
    else:
        so_link = so_versioned

    # Provide libc++.so and libc++abi.so symlinks alongside libc++_hermetic.so so any
    # explicit -lc++ / -lc++abi (or Clang's -stdlib=libc++ driver injection when
    # -nodefaultlibs is disabled) resolves to the private-versioned shared library
    # and records DT_NEEDED: <soname>.
    for alias_name in ("libc++.so", "libc++abi.so"):
        if alias_name != unversioned_name and alias_name != soname:
            alias_file = ctx.actions.declare_file(ctx.label.name + "/" + alias_name)
            ctx.actions.symlink(output = alias_file, target_file = so_versioned)
            additional_libs.append(alias_file)

    toolchain_import_info = CcToolchainImportInfo(
        compilation_context = CompilationContextInfo(
            headers = depset(),
            injected_headers = depset(),
            includes = depset(),
            frameworks = depset(),
        ),
        linking_context = LinkingContextInfo(
            dynamic_libraries = depset([so_link]),
            static_libraries = depset(),
            runtime_paths = depset(),
            additional_libs = depset(additional_libs),
        ),
    )

    return [
        # DefaultInfo exposes only the versioned SONAME shared object so it can
        # be wrapped by libcxx_runtime_lib (for cc_runtimes_toolchain) and
        # packaged into wheels without pulling duplicate linker symlinks.
        DefaultInfo(files = depset([so_versioned])),
        OutputGroupInfo(
            linker_files = depset([so_link] + additional_libs),
            shared_lib = depset([so_versioned]),
            version_script = depset([version_script]),
        ),
        toolchain_import_info,
    ]

hermetic_libcxx_so = rule(
    implementation = _hermetic_libcxx_so_impl,
    attrs = {
        "clangxx": attr.label(
            mandatory = True,
            allow_single_file = True,
            doc = "Host clang++ binary used as the linker driver.",
        ),
        "ld": attr.label(
            mandatory = True,
            allow_single_file = True,
            doc = "Host ld.lld binary.",
        ),
        "distro_libs": attr.label(
            mandatory = True,
            allow_files = True,
            doc = "Auxiliary host shared libraries required to run clang++/ld.lld.",
        ),
        "std_libs": attr.label(
            mandatory = True,
            providers = [CcToolchainImportInfo],
            doc = "Target LLVM std_libs cc_toolchain_import providing libc++.a and libc++abi.a.",
        ),
        "libclang_rt": attr.label(
            mandatory = True,
            providers = [CcToolchainImportInfo],
            doc = "Target libclang_rt builtins cc_toolchain_import.",
        ),
        "sysroot": attr.label(
            mandatory = True,
            doc = "Target sysroot package target.",
        ),
        "sys_libs": attr.label(
            mandatory = True,
            providers = [CcToolchainImportInfo],
            doc = "Target sysroot sys_libs cc_toolchain_import.",
        ),
        "target": attr.string(
            mandatory = True,
            doc = "Clang target triple (e.g. x86_64-linux-gnu or aarch64-linux-gnu).",
        ),
        "llvm_version": attr.string(
            mandatory = True,
            doc = "LLVM major version substituted for {LLVM_VERSION} in soname and symbol_version.",
        ),
        "soname": attr.label(
            default = Label("//common:libcxx_soname"),
            providers = [BuildSettingInfo],
            doc = "String build setting specifying the ELF DT_SONAME and output filename of the relinked shared library (supports {LLVM_VERSION}).",
        ),
        "symbol_version": attr.label(
            default = Label("//common:libcxx_symbol_version"),
            providers = [BuildSettingInfo],
            doc = "String build setting specifying the private ELF symbol version node (supports {LLVM_VERSION}).",
        ),
    },
    provides = [DefaultInfo, OutputGroupInfo, CcToolchainImportInfo],
    doc = """Relinks static libc++.a and libc++abi.a into a single shared library with a
private ELF symbol version and custom SONAME.

All exported symbols receive the configured symbol version except replaceable
global operator new / operator delete overloads (_Znw*, _Zna*, _Zdl*, _Zda*),
which remain unversioned global symbols to preserve sanitizer and allocator
interposition.

Caveat (prebuilt archives vs. target sysroot glibc):
Upstream LLVM's prebuilt libc++.a and libc++abi.a are compiled on the LLVM
release builder's host glibc (which may be newer than the target sysroot, e.g.,
Ubuntu 18.04 / glibc 2.27). Relinking them against an older sysroot binds
unversioned references (such as pthread_* and stat/lstat/fstat) to the older
sysroot's glibc/libpthread/libgcc_s, but relies on the archives being compiled
with -fPIC and only referencing symbols present in the target sysroot. If a
future LLVM release introduces references to newer glibc symbols (e.g.
__isoc23_strtol@GLIBC_2.38), linking will fail via -Wl,-z,defs; resolving that
requires bumping the target sysroot or building libc++/libc++abi from source
against the target sysroot.
""",
)

_CC_RUNTIMES_TOOLCHAIN_TYPE = "@bazel_tools//tools/cpp:cc_runtimes_toolchain_type"

CcRuntimesInfo = provider(
    doc = "Information about runtime libraries to link into C++ targets.",
    fields = {
        "runtimes": "List of CcInfo-providing targets to link and stage at runtime.",
        "copts": "List of compiler flags required alongside these runtimes.",
    },
)

def _libcxx_runtime_lib_impl(ctx):
    so_file = ctx.file.shared_library
    cc_toolchain = find_cpp_toolchain(ctx)
    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )

    # Expose only dynamic_library (no static_library/pic_static_library) so
    # rules_cc links libc++_hermetic.so.X, emits its _solib_* RPATH, and stages
    # it into *.runfiles even when linkstatic = True or --dynamic_mode=off.
    # Use dynamic_library_symlink_path = so_file.basename so the symlink is
    # placed directly at _solib_<cpu>/libc++_hermetic.so.X rather than inside
    # a mangled subdirectory, keeping RPATHs clean and compatible with tools
    # that scan _solib_* directories.
    library_to_link = cc_common.create_library_to_link(
        actions = ctx.actions,
        feature_configuration = feature_configuration,
        cc_toolchain = cc_toolchain,
        dynamic_library = so_file,
        dynamic_library_symlink_path = so_file.basename,
    )
    linker_input = cc_common.create_linker_input(
        owner = ctx.label,
        libraries = depset([library_to_link]),
    )
    linking_context = cc_common.create_linking_context(
        linker_inputs = depset([linker_input]),
    )
    runtime_file = library_to_link.dynamic_library
    return [
        CcInfo(linking_context = linking_context),
        DefaultInfo(
            files = depset([runtime_file]),
            runfiles = ctx.runfiles(files = [runtime_file]),
        ),
    ]

libcxx_runtime_lib = rule(
    implementation = _libcxx_runtime_lib_impl,
    attrs = {
        "shared_library": attr.label(
            mandatory = True,
            allow_single_file = True,
            doc = "Hermetic libc++ shared library target (e.g. hermetic_libcxx_so).",
        ),
    },
    toolchains = use_cpp_toolchain(),
    fragments = ["cpp"],
    provides = [CcInfo, DefaultInfo],
    doc = """Wraps a hermetic_libcxx_so output into CcInfo and DefaultInfo without
depending on @bazel_tools//tools/cpp:cc_runtimes_toolchain_type, avoiding
toolchain dependency cycles.
""",
)

def _cc_runtimes_toolchain_impl(ctx):
    # Keep exec-configuration build tools (e.g. protoc) statically linked and
    # self-contained by returning empty runtimes in tool configurations, while
    # still exposing shared_lib for libcxx_shared_runtime.
    if ctx.configuration.is_tool_configuration():
        runtimes = []
        copts = []
    else:
        runtimes = ctx.attr.runtimes
        copts = ctx.attr.copts
    shared_lib = depset(transitive = [t[DefaultInfo].files for t in ctx.attr.runtimes])
    return [
        platform_common.ToolchainInfo(
            cc_runtimes_info = CcRuntimesInfo(
                runtimes = runtimes,
                copts = copts,
            ),
            shared_lib = shared_lib,
        ),
    ]

cc_runtimes_toolchain = rule(
    implementation = _cc_runtimes_toolchain_impl,
    attrs = {
        "runtimes": attr.label_list(
            providers = [CcInfo],
            doc = "CcInfo-providing runtime library targets to link into C++ targets.",
        ),
        "copts": attr.string_list(
            doc = "Compilation flags to prepend alongside these runtime libraries.",
        ),
    },
    doc = """Provides a @bazel_tools//tools/cpp:cc_runtimes_toolchain_type toolchain
supplying runtime libraries (such as libc++_hermetic.so.X) to C++ rules.
""",
)

def _libcxx_shared_runtime_impl(ctx):
    runtimes_toolchain = ctx.toolchains[_CC_RUNTIMES_TOOLCHAIN_TYPE]
    files = getattr(runtimes_toolchain, "shared_lib", depset()) if runtimes_toolchain else depset()
    return [
        DefaultInfo(
            files = files,
            runfiles = ctx.runfiles(transitive_files = files),
        ),
    ]

libcxx_shared_runtime = rule(
    implementation = _libcxx_shared_runtime_impl,
    toolchains = [
        config_common.toolchain_type(
            _CC_RUNTIMES_TOOLCHAIN_TYPE,
            mandatory = False,
        ),
    ],
    doc = """Exposes the active C++ runtimes toolchain's shared libc++ library
(configured via //common:libcxx_soname when linking dynamically against libc++,
empty otherwise) for runtime data deps or packaging.
""",
)
