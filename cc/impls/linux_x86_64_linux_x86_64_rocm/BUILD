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

# ==============================================================================
# Tools: Linux x86_64, Sysroot: Linux x86_64, ROCm
# ==============================================================================

load("@config_rocm_hipcc//rocm:build_defs.bzl", "hipcc_config")
load("@rules_cc//cc:defs.bzl", "cc_toolchain")
load("//cc/config:constants.bzl", "LIBCXX_FLAGS")
load("//cc/rocm/features:rocm_hipcc_feature.bzl", "rocm_hipcc_feature")
load(
    "//cc/sanitizers:features.bzl",
    "cc_toolchain_import_asan_feature",
    "cc_toolchain_import_tsan_feature",
)
load("//third_party/rules_cc_toolchain:toolchain_config.bzl", "cc_toolchain_config")
load("//third_party/rules_cc_toolchain/features:cc_toolchain_import.bzl", "cc_toolchain_import")
load("//third_party/rules_cc_toolchain/features:features.bzl", "cc_feature", "cc_toolchain_import_feature")

package(
    default_visibility = [
        "//cc:__pkg__",
    ],
)

ROCM_TOOLS = {
    "gcc": "wrappers/hipcc_wrapper",
    "cpp": "wrappers/clang++",
    "ld": "wrappers/ld",
    "ar": "wrappers/ar",
    "gcov": "wrappers/idler",
    "llvm-cov": "wrappers/idler",
    "nm": "wrappers/idler",
    "objdump": "wrappers/idler",
    "strip": "wrappers/idler",
}

# =============================================================================
# Host LLVM selection: hermetic (@llvm_linux_x86_64) vs. system clang
# (@local_llvm_linux_x86_64), picked with --@rules_ml_toolchain//common:enable_hermetic_cc
# =============================================================================

alias(
    name = "_llvm_all",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:all",
        "//conditions:default": "@local_llvm_linux_x86_64//:all",
    }),
)

alias(
    name = "_llvm_clang",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:clang",
        "//conditions:default": "@local_llvm_linux_x86_64//:clang",
    }),
)

alias(
    name = "_llvm_clang++",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:clang++",
        "//conditions:default": "@local_llvm_linux_x86_64//:clang++",
    }),
)

alias(
    name = "_llvm_ar",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:ar",
        "//conditions:default": "@local_llvm_linux_x86_64//:ar",
    }),
)

alias(
    name = "_llvm_ld",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:ld",
        "//conditions:default": "@local_llvm_linux_x86_64//:ld",
    }),
)

alias(
    name = "_llvm_strip",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:strip",
        "//conditions:default": "@local_llvm_linux_x86_64//:strip",
    }),
)

alias(
    name = "_llvm_distro_libs",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:distro_libs",
        "//conditions:default": "@local_llvm_linux_x86_64//:distro_libs",
    }),
)

alias(
    name = "_llvm_asan_ignorelist",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:asan_ignorelist",
        "//conditions:default": "@local_llvm_linux_x86_64//:asan_ignorelist",
    }),
)

alias(
    name = "_llvm_compiler_incs",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:compiler_incs",
        "//conditions:default": "@local_llvm_linux_x86_64//:compiler_incs",
    }),
)

alias(
    name = "_llvm_libclang_rt",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:libclang_rt",
        "//conditions:default": "@local_llvm_linux_x86_64//:libclang_rt",
    }),
)

alias(
    name = "_llvm_rt_asan",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:rt_asan",
        "//conditions:default": "@local_llvm_linux_x86_64//:rt_asan",
    }),
)

alias(
    name = "_llvm_rt_tsan",
    actual = select({
        "//common:is_hermetic_cc_enabled": "@llvm_linux_x86_64//:rt_tsan",
        "//conditions:default": "@local_llvm_linux_x86_64//:rt_tsan",
    }),
)

# =============================================================================
# ROCm HIPcc Feature
# =============================================================================

rocm_hipcc_feature(
    name = "rocm_hipcc_feature",
    amdgpu_targets = hipcc_config().gpu_architectures,
    clang_resources_dir = hipcc_config().clang_resources_dir,
    clang_version = hipcc_config().clang_version,
    enabled = True,
    hipcc_path = hipcc_config().hipcc_path,
    host_compiler = ":_llvm_clang",
    rocm_path = hipcc_config().rocm_path,
    rocm_toolkit = "@config_rocm_hipcc//rocm:toolchain_data",
    visibility = ["//visibility:public"],
)

# =============================================================================
# Filegroups
# =============================================================================

filegroup(
    name = "wrappers",
    srcs = ["//cc/impls/linux_x86_64_linux_x86_64_rocm/wrappers:all"],
    visibility = ["//visibility:public"],
)

filegroup(
    name = "rocm_toolkit_files",
    srcs = [
        "@config_rocm_hipcc//rocm:toolchain_data",
    ],
)

cc_toolchain_import(
    name = "empty_startup_libs",
    deps = [],
)

alias(
    name = "startup_libs",
    actual = "@sysroot_linux_x86_64//:startup_libs",
    visibility = ["//visibility:public"],
)

cc_toolchain_import_feature(
    name = "startup_libs_feature",
    enabled = select({
        "//common:is_hermetic_libraries_enabled": True,
        "//conditions:default": False,
    }),
    toolchain_import = ":startup_libs",
)

# buildifier: leave-alone
cc_toolchain_import(
    name = "imports",
    deps = [
        # Always include hermetic C++ standard library headers - needed for GPU compilation
        # GPU compilation requires hermetic headers (system headers incompatible with ROCm clang)
        # Host compilation will use system headers when HOST_SYSROOT is set (via wrapper override)
        # Host and device code must agree on the standard library, so :std_incs follows
        # --@rules_ml_toolchain//common:stdlib for both: .cu.cc files emit host code too and
        # have to link against objects built by the host compiler.
        # IMPORTANT: std_incs must come before compiler_incs to ensure correct stdatomic.h resolution
        # The sysroot C++ stdatomic.h wrapper uses #include_next to find clang's built-in stdatomic.h
        ":std_incs",
        # Hermetic LLVM headers
        ":_llvm_compiler_incs",
        "@sysroot_linux_x86_64//:sys_incs",
        ":std_libs",
        "@sysroot_linux_x86_64//:sys_libs",
        ":_llvm_libclang_rt",
    ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_static_libstdcxx",
    flag_values = {
        "//common:stdlib": "libstdc++",
        "//common:static_libcxx": "True",
    },
)

config_setting(
    name = "is_libcxx_hermetic",
    flag_values = {
        "//common:stdlib": "libc++",
        "//common:enable_hermetic_cc": "True",
    },
)

config_setting(
    name = "is_libcxx_local",
    flag_values = {
        "//common:stdlib": "libc++",
        "//common:enable_hermetic_cc": "False",
    },
)

# Feature to force static linking of libstdc++
# Use compiler's built-in flags for static linking
cc_feature(
    name = "static_link_libstdcxx",
    enabled = select({
        ":is_static_libstdcxx": True,
        "//conditions:default": False,
    }),
    linker_flags = [
        "-static-libstdc++",
        "-static-libgcc",
    ],
)

cc_toolchain_import_feature(
    name = "imports_feature",
    enabled = True,
    static_link_flags = select({
        "//common:is_static_libcxx": LIBCXX_FLAGS,
        "//conditions:default": [],
    }),
    toolchain_import = ":imports",
)

cc_toolchain_import(
    name = "asan_import",
    deps = [
        ":_llvm_libclang_rt",
        ":_llvm_rt_asan",
    ],
)

cc_toolchain_import(
    name = "tsan_import",
    deps = [
        ":_llvm_libclang_rt",
        ":_llvm_rt_tsan",
    ],
)

cc_toolchain_import_asan_feature(
    name = "asan",
    link_mode_flags = select({
        "//common:is_dynamic_sanitizer_runtime": ["-shared-libsan"],
        "//conditions:default": [],
    }),
    toolchain_import = ":asan_import",
)

cc_toolchain_import_tsan_feature(
    name = "tsan",
    link_mode_flags = select({
        "//common:is_dynamic_sanitizer_runtime": ["-shared-libsan"],
        "//conditions:default": [],
    }),
    toolchain_import = ":tsan_import",
)

# Conditional hermetic libraries feature
# Disabled by default for XLA (to avoid -nodefaultlibs issues with ROCm)
# Can be enabled via --@rules_ml_toolchain//common:enable_hermetic_libraries=True
cc_feature(
    name = "hermetic_libraries_conditional",
    cc_flags = ["-nostdinc++"],
    compiler_flags = ["-nostdinc"],
    enabled = select({
        "//common:is_hermetic_libraries_enabled": True,
        "//conditions:default": False,
    }),
    linker_flags = [
        "-nostdlib",
        "-nodefaultlibs",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "all",
    srcs = [
        ":imports",
        ":rocm_toolkit_files",
        ":startup_libs",
        ":wrappers",
        ":_llvm_all",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "compiler",
    srcs = [
        ":asan_import",
        ":tsan_import",
        ":imports",
        ":rocm_toolkit_files",
        ":wrappers",
        ":_llvm_clang",
        ":_llvm_clang++",
        ":_llvm_distro_libs",
        ":_llvm_asan_ignorelist",
        "//common:sanitizers_compile_ignorelist",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "linker",
    srcs = [
        ":compiler",
        ":rocm_toolkit_files",
        ":startup_libs",
        ":wrappers",
        "//cc/rocm/features:global_symbol_version_script",
        ":_llvm_distro_libs",
        ":_llvm_ld",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "ar",
    srcs = [
        ":rocm_toolkit_files",
        ":wrappers",
        ":_llvm_ar",
        ":_llvm_distro_libs",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "strip",
    srcs = [
        ":wrappers",
        ":_llvm_distro_libs",
        ":_llvm_strip",
    ],
)

# =============================================================================
# Features
# =============================================================================

FEATURES_ESSENTIAL = [
    "//cc/features:include_paths",
    "//cc/features:external_include_paths",
    # Conditional hermetic libraries (disabled by default for XLA)
    ":hermetic_libraries_conditional",
    # Library imports
    ":imports_feature",
    ":startup_libs_feature",
    ":static_link_libstdcxx",

    # ROCm-specific features
    ":rocm_hipcc_feature",
    "//cc/rocm/features:rocm_defines",
    "//cc/rocm/features:rocm_hermetic",
    "//cc/rocm/features:rocm_warnings",
    "//cc/rocm/features:rocm_compiler_rt",
    "//cc/rocm/features:rocm_global_symbol_version_script",
    "//cc/features:no_solib_rpaths",
    "//cc/features:runtime_library_search_directories",

    # Toolchain configuration
    "//third_party/rules_cc_toolchain/features:warnings",
    "//third_party/rules_cc_toolchain/features:reproducible",
    "//third_party/rules_cc_toolchain/features:use_lld",
    "//cc/features/linux/x86_64:sysroot",
    # PIC / PIE flags
    "//third_party/rules_cc_toolchain/features:supports_pic",
    "//third_party/rules_cc_toolchain/features:position_independent_code",
    "//third_party/rules_cc_toolchain/features:position_independent_executable",

    # Optimization flags
    "//third_party/rules_cc_toolchain/features:garbage_collect_symbols",
    "//cc/features:constants_merge",
    "//cc/features:dbg",
    "//cc/features:fastbuild",
    "//cc/features:opt",
    "//cc/features:detect_issues",

    # C++ standard flags
    "//third_party/rules_cc_toolchain/features:c++11",
    "//third_party/rules_cc_toolchain/features:c++14",
    "//third_party/rules_cc_toolchain/features:c++17",
    "//third_party/rules_cc_toolchain/features:c++20",

    # Other flags
    "//cc/features:allow_shlib_undefined",
    "//cc/features:exclude_libstdcxx_fs",
    "//cc/features:supports_dynamic_linker",
    "//cc/features:supports_start_end_lib_feature",

    # Sanitizers
    ":asan",
    ":tsan",
] + select({
    "//common:is_stdlib_libcxx": [
        "//cc/features:libc++",
    ],
    "//conditions:default": [],
})

# =============================================================================
# Toolchain Configuration
# =============================================================================

_ROCM_HIPCC_RESOURCE_INCLUDE_DIRS = ([
    "%package(@@" + hipcc_config().repo_name + "//rocm)%/" + hipcc_config().clang_resources_dir + "/include",
    hipcc_config().clang_resources_dir_realpath + "/include",
] if hipcc_config().clang_resources_dir else [])

cc_toolchain_config(
    name = "config",
    archiver = ":_llvm_ar",
    c_compiler = ":_llvm_clang",
    cc_compiler = ":_llvm_clang++",
    compiler_features = FEATURES_ESSENTIAL,
    cxx_builtin_include_directories = _ROCM_HIPCC_RESOURCE_INCLUDE_DIRS,
    linker = ":_llvm_ld",
    strip_tool = ":_llvm_strip",
    target_cpu = "x86_64",
    target_system_name = "local",
    tool_paths = ROCM_TOOLS,
)

cc_toolchain(
    name = "toolchain",
    all_files = ":all",
    ar_files = ":ar",
    as_files = ":compiler",
    compiler_files = ":compiler",
    dwp_files = ":all",
    linker_files = ":linker",
    objcopy_files = ":all",
    strip_files = ":strip",
    supports_param_files = 1,
    toolchain_config = ":config",
    toolchain_identifier = "toolchain_linux_x86_64_linux_x86_64_rocm_id",
)

# Aliases to select between libc++ (hermetic or local LLVM) and libstdc++
alias(
    name = "std_incs",
    actual = select({
        ":is_libcxx_hermetic": "@llvm_linux_x86_64//:std_incs",
        ":is_libcxx_local": "@local_llvm_linux_x86_64//:std_incs",
        "//conditions:default": "@sysroot_linux_x86_64//:std_incs",
    }),
)

alias(
    name = "std_libs",
    actual = select({
        ":is_libcxx_hermetic": "@llvm_linux_x86_64//:std_libs",
        ":is_libcxx_local": "@local_llvm_linux_x86_64//:std_libs",
        "//conditions:default": "@sysroot_linux_x86_64//:std_libs",
    }),
)
