# Copyright 2025 Google LLC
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
# Tools: Linux x86_64, Sysroot: Linux x86_64, CUDA
# ==============================================================================

load("@local_config_cuda//cuda:build_defs.bzl", "if_cuda", "if_cuda_hermetic_clang")
load("@rules_cc//cc:defs.bzl", "cc_toolchain")
load("//cc/config:constants.bzl", "LIBCXX_FLAGS")
load("//cc/layering_check:build_defs.bzl", "cc_toolchain_with_cppmap")
load(
    "//cc/sanitizers:features.bzl",
    "cc_toolchain_import_asan_feature",
    "cc_toolchain_import_tsan_feature",
)
load("//third_party/rules_cc_toolchain:toolchain_config.bzl", "cc_toolchain_config")
load("//third_party/rules_cc_toolchain/features:cc_toolchain_import.bzl", "cc_toolchain_import")
load("//third_party/rules_cc_toolchain/features:features.bzl", "cc_toolchain_import_feature")

package(
    default_visibility = [
        "//cc:__pkg__",
    ],
)

CUDA_TOOLS = if_cuda_hermetic_clang(
    {
        "gcc": "wrappers/clang",
        "cpp": "wrappers/clang++",
        "ld": "wrappers/ld",
        "ar": "wrappers/ar",
        "gcov": "wrappers/idler",
        "llvm-cov": "wrappers/idler",
        "nm": "wrappers/idler",
        "objdump": "wrappers/idler",
        "strip": "wrappers/idler",
    },
    {
        "gcc": "wrappers/nvcc_wrapper",
        "cpp": "wrappers/clang++",
        "ld": "wrappers/ld",
        "ar": "wrappers/ar",
        "gcov": "wrappers/idler",
        "llvm-cov": "wrappers/idler",
        "nm": "wrappers/idler",
        "objdump": "wrappers/idler",
        "strip": "wrappers/idler",
    },
)

filegroup(
    name = "wrappers",
    srcs = [
        "//cc/impls/linux_x86_64_linux_x86_64_cuda/wrappers:all",
    ],
    visibility = ["//visibility:public"],
)

# TODO(ybaturina): rename to "cuda_bin"
filegroup(
    name = "cuda_nvcc",
    srcs = if_cuda([
        "@cuda_nvcc//:bin",
        "@cuda_nvcc//:nvvm",
        "@cuda_nvvm//:cicc",
    ]),
)

alias(
    name = "cuda_nvcc_feature",
    actual = "@cuda_nvcc//:feature",
    visibility = ["//visibility:public"],
)

alias(
    name = "startup_libs",
    actual = "@sysroot_linux_x86_64//:startup_libs",
    visibility = ["//visibility:public"],
)

cc_toolchain_import_feature(
    name = "startup_libs_feature",
    enabled = True,
    toolchain_import = ":startup_libs",
)

alias(
    name = "std_incs",
    actual = select({
        "//common:is_stdlib_libcxx": "@llvm_linux_x86_64//:std_incs",
        "//conditions:default": "@sysroot_linux_x86_64//:std_incs",
    }),
)

alias(
    name = "std_libs",
    actual = select({
        "//common:is_dynamic_libcxx": "//cc/libcxx:linux_x86_64_linux_x86_64",
        "//common:is_stdlib_libcxx": "@llvm_linux_x86_64//:std_libs",
        "//conditions:default": "@sysroot_linux_x86_64//:std_libs",
    }),
)

# buildifier: leave-alone
cc_toolchain_import(
    name = "imports",
    deps = [
        "@rules_ml_toolchain//gpu/cuda/clang:inject_cuda_runtime_wrapper",
        ":std_incs",
        "@llvm_linux_x86_64//:compiler_incs",
        "@sysroot_linux_x86_64//:sys_incs",
        ":std_libs",
        "@sysroot_linux_x86_64//:sys_libs",
        "@sysroot_linux_x86_64//:openmp",
        "@llvm_linux_x86_64//:libclang_rt",
    ],
    visibility = ["//visibility:public"],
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
        "@llvm_linux_x86_64//:libclang_rt",
        "@llvm_linux_x86_64//:rt_asan",
    ],
)

cc_toolchain_import(
    name = "tsan_import",
    deps = [
        "@llvm_linux_x86_64//:libclang_rt",
        "@llvm_linux_x86_64//:rt_tsan",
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

# buildifier: leave-alone
filegroup(
    name = "all",
    srcs = [
        ":cuda_nvcc",
        ":imports",
        ":wrappers",
        ":startup_libs",
        "@llvm_linux_x86_64//:all",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "compiler",
    srcs = [
        ":asan_import",
        ":tsan_import",
        ":cuda_nvcc",
        ":imports",
        ":wrappers",
        "@llvm_linux_x86_64//:clang",
        "@llvm_linux_x86_64//:clang++",
        "@llvm_linux_x86_64//:scan_deps",
        "@llvm_linux_x86_64//:distro_libs",
        "@llvm_linux_x86_64//:asan_ignorelist",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "linker",
    srcs = [
        ":compiler",
        ":cuda_nvcc",
        ":wrappers",
        "@llvm_linux_x86_64//:ld",
        ":startup_libs",
        "@llvm_linux_x86_64//:distro_libs",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "ar",
    srcs = [
        ":cuda_nvcc",
        ":wrappers",
        "@llvm_linux_x86_64//:ar",
        "@llvm_linux_x86_64//:distro_libs",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "objcopy",
    srcs = [
        ":wrappers",
        "@llvm_linux_x86_64//:objcopy",
        "@llvm_linux_x86_64//:distro_libs",
    ],
)

# buildifier: leave-alone
filegroup(
    name = "strip",
    srcs = [
        ":wrappers",
        "@llvm_linux_x86_64//:strip",
        "@llvm_linux_x86_64//:distro_libs",
    ],
)

FEATURES_ESSENTIAL = [
    "//cc/features:dependency_file",
    "//cc/features:include_paths",
    "//cc/features:external_include_paths",

    # Hermetic features required before import
    "//third_party/rules_cc_toolchain/features:hermetic",
    "//gpu/cuda/features:hermetic_cuda",
    ":imports_feature",
    ":cuda_nvcc_feature",

    # C++ modules
    "//cc/features:cpp_modules",
    "//cc/features:cpp_module_modmap_file",
    "//cc/features:cpp20_module_compile_flags",
    "//cc/features:random_seed",

    # Toolchain configuration
    "//third_party/rules_cc_toolchain/features:warnings",
    "//third_party/rules_cc_toolchain/features:errors",
    "//third_party/rules_cc_toolchain/features:reproducible",
    "//third_party/rules_cc_toolchain/features:use_lld",
    "//cc/features/linux/x86_64:sysroot",
    ":startup_libs_feature",
    "//third_party/rules_cc_toolchain/features:coverage",
    #"//cc/features:clang19",    # TODO: Add a selection mechanism based on the Clang version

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
    #"//cc/features:detect_issues_ext",   # Non-hermetic builds don't include these flags

    # C++ standard flags
    "//third_party/rules_cc_toolchain/features:c++11",
    "//third_party/rules_cc_toolchain/features:c++14",
    "//third_party/rules_cc_toolchain/features:c++17",
    "//third_party/rules_cc_toolchain/features:c++20",

    # Other flags
    "//cc/features:allow_shlib_undefined",
    "//cc/features:supports_dynamic_linker",
    "//cc/features:supports_start_end_lib_feature",

    # Sanitizers
    ":asan",
    ":tsan",
] + select({
    "//common:is_stdlib_libcxx": [
        "//cc/features:libc++",
        "//gpu/cuda/features:libc++_x86_enable",
    ],
    "//conditions:default": [],
}) + select({
    "//common:is_dynamic_libcxx": [
        "//cc/features:no_solib_rpaths",
        "//cc/features:runtime_library_search_directories",
        "//cc/features:static_link_cpp_runtimes",
    ],
    "//conditions:default": [],
})

cc_toolchain_config(
    name = "config",
    archiver = "@llvm_linux_x86_64//:ar",
    c_compiler = "@llvm_linux_x86_64//:clang",
    cc_compiler = "@llvm_linux_x86_64//:clang++",
    compiler_features = FEATURES_ESSENTIAL,
    headers_parser = "@llvm_linux_x86_64//:clang",
    linker = "@llvm_linux_x86_64//:ld",
    module_deps_scanner = "@llvm_linux_x86_64//:scan_deps",
    strip_tool = "@llvm_linux_x86_64//:strip",
    target_cpu = "x86_64",
    target_system_name = "local",
    tool_paths = CUDA_TOOLS,
)

cc_toolchain_with_cppmap(
    name = "toolchain",
    all_files = ":all",
    ar_files = ":ar",
    compiler_files = ":compiler",
    dwp_files = ":all",
    dynamic_runtime_lib = select({
        "//common:is_dynamic_libcxx": "//cc/libcxx:linux_x86_64_linux_x86_64",
        "//conditions:default": None,
    }),
    linker_files = ":linker",
    objcopy_files = ":objcopy",
    static_runtime_lib = select({
        "//common:is_dynamic_libcxx": "//cc/libcxx:empty_runtime_libs",
        "//conditions:default": None,
    }),
    strip_files = ":strip",
    supports_param_files = 1,
    toolchain_config = ":config",
    toolchain_identifier = "toolchain_linux_x86_64_linux_x86_64_id",
)
