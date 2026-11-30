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

load("@bazel_skylib//rules:common_settings.bzl", "bool_flag", "string_flag")
load("//gpu/cuda:enable_cuda_flag.bzl", "enable_cuda_flag")

package(default_visibility = ["//visibility:public"])

constraint_setting(
    name = "toolchain_mode",
    default_constraint_value = ":essential",
)

constraint_value(
    name = "essential",
    constraint_setting = ":toolchain_mode",
)

#######################################################
# Platforms definitions and config settings
platform(
    name = "linux_x86_64",
    constraint_values = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
        ":essential",
    ],
)

platform(
    name = "linux_aarch64",
    constraint_values = [
        "@platforms//os:linux",
        "@platforms//cpu:aarch64",
    ],
)

platform(
    name = "macos_aarch64",
    constraint_values = [
        "@platforms//os:macos",
        "@platforms//cpu:aarch64",
    ],
)

platform(
    name = "windows_x86_64",
    constraint_values = [
        "@platforms//os:windows",
        "@platforms//cpu:x86_64",
    ],
)

config_setting(
    name = "is_linux_x86_64",
    constraint_values = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
    ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_linux_aarch64",
    constraint_values = [
        "@platforms//os:linux",
        "@platforms//cpu:aarch64",
    ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_linux_armhf",
    constraint_values =
        [
            "@platforms//cpu:armv7e-mf",
            "@platforms//os:linux",
        ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_linux_ppc64le",
    constraint_values =
        [
            "@platforms//cpu:ppc64le",
            "@platforms//os:linux",
        ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_macos_aarch64",
    constraint_values = [
        "@platforms//os:macos",
        "@platforms//cpu:aarch64",
    ],
    visibility = ["//visibility:public"],
)

config_setting(
    name = "is_windows_x86_64",
    constraint_values = [
        "@platforms//os:windows",
        "@platforms//cpu:x86_64",
    ],
    visibility = ["//visibility:public"],
)

#######################################################
# Hermetic C++ flags

bool_flag(
    name = "enable_hermetic_cc",
    build_setting_default = True,
)

config_setting(
    name = "is_hermetic_cc_enabled",
    flag_values = {
        ":enable_hermetic_cc": "True",
    },
)

bool_flag(
    name = "enable_hermetic_libraries",
    build_setting_default = False,
)

config_setting(
    name = "is_hermetic_libraries_enabled",
    flag_values = {
        ":enable_hermetic_libraries": "True",
    },
)

string_flag(
    name = "stdlib",
    build_setting_default = "libstdc++",
)

config_setting(
    name = "is_stdlib_libcxx",
    flag_values = {
        ":stdlib": "libc++",
    },
)

bool_flag(
    name = "static_libcxx",
    build_setting_default = True,
)

config_setting(
    name = "is_static_libcxx",
    flag_values = {
        ":static_libcxx": "True",
    },
)

# Controls whether the ASan/TSan sanitizer runtime is linked dynamically
# (clang's `-shared-libsan`) instead of the default static link. Enable with
# '--@rules_ml_toolchain//common:dynamic_sanitizer_runtime'.
bool_flag(
    name = "dynamic_sanitizer_runtime",
    build_setting_default = False,
)

config_setting(
    name = "is_dynamic_sanitizer_runtime",
    flag_values = {
        ":dynamic_sanitizer_runtime": "True",
    },
)

# Which sanitizer is active for this build, if any. This can't be read back
# off of '--features=asan'/'--features=tsan' from within a tool reached via
# the native '--run_under' flag (e.g. the sanitizer_wrapper itself): Bazel
# transitions '--run_under' tool dependencies to a configuration with
# sanitizer coverage features force-disabled (features=[-asan]) regardless
# of the wrapped test's own features, precisely so the wrapper isn't itself
# built as if it needed instrumenting. So configs that enable a sanitizer
# must also set this flag explicitly (e.g. 'build:asan
# --@rules_ml_toolchain//common:active_sanitizer=asan'); it's a plain
# build_setting, not tied to the cc toolchain, so it isn't subject to that
# transition and reads the same in the test and in its --run_under tool.
string_flag(
    name = "active_sanitizer",
    build_setting_default = "none",
    values = [
        "none",
        "asan",
        "tsan",
    ],
)

# Matches a dynamically-linked ASan build specifically (as opposed to tsan,
# or asan linked statically). Used by the sanitizer_wrapper to decide which
# single sanitizer runtime .so, if any, it should LD_PRELOAD.
config_setting(
    name = "is_dynamic_asan",
    flag_values = {
        ":dynamic_sanitizer_runtime": "True",
        ":active_sanitizer": "asan",
    },
)

# Same as ":is_dynamic_asan", for tsan.
config_setting(
    name = "is_dynamic_tsan",
    flag_values = {
        ":dynamic_sanitizer_runtime": "True",
        ":active_sanitizer": "tsan",
    },
)

#######################################################
# Enable CUDA support flags
#
# Enable with '--@local_config_cuda//:enable_cuda', or indirectly with
# ./configure or '--config=cuda'.
enable_cuda_flag(
    name = "enable_cuda",
    build_setting_default = False,
    enable_override = select({
        ":define_using_cuda_nvcc": True,
        "//conditions:default": False,
    }),
)

# Config setting to keep `--define=using_cuda_nvcc=true` working.
# TODO(b/174244321): Remove when downstream projects have been fixed, along
# with the enable_cuda_flag rule in cuda:build_defs.bzl.tpl.
config_setting(
    name = "define_using_cuda_nvcc",
    define_values = {"using_cuda_nvcc": "true"},
    visibility = ["//visibility:private"],
)

# Config setting whether CUDA support has been requested.
#
# Enable path: ./configure > --config=cuda (.tf_configure.bazelrc)
#     > --//tensorflow:enable_cuda (.bazelrc) > :is_cuda_enabled
config_setting(
    name = "is_cuda_enabled",
    flag_values = {":enable_cuda": "True"},
)

config_setting(
    name = "is_cuda_disabled",
    flag_values = {":enable_cuda": "False"},
)

# Config setting for CUDA stub rpaths.
bool_flag(
    name = "cuda_rpath",
    build_setting_default = True,
)

config_setting(
    name = "enable_cuda_rpath",
    flag_values = {
        ":cuda_rpath": "True",
        "@local_config_cuda//:enable_cuda": "True",
    },
)

# Flag for linking static CUDA libs
bool_flag(
    name = "link_cuda_static_libs",
    build_setting_default = False,
)

config_setting(
    name = "is_cuda_static_linking_enabled",
    flag_values = {
        ":link_cuda_static_libs": "True",
    },
)

# Flag for linking static CUDA NVRTC libs
bool_flag(
    name = "link_nvrtc_static_libs",
    build_setting_default = False,
)

config_setting(
    name = "is_nvrtc_static_linking_enabled",
    flag_values = {
        ":link_nvrtc_static_libs": "True",
    },
)

# Flag for linking static CUDA CUDNN libs
bool_flag(
    name = "link_cudnn_static_libs",
    build_setting_default = False,
)

config_setting(
    name = "is_cudnn_static_linking_enabled",
    flag_values = {
        ":link_cudnn_static_libs": "True",
    },
)

#######################################################
# Enable SYCL support flags

bool_flag(
    name = "enable_sycl",
    build_setting_default = False,
)

config_setting(
    name = "is_sycl_enabled",
    flag_values = {
        ":enable_sycl": "True",
    },
)

config_setting(
    name = "is_sycl_disabled",
    flag_values = {
        ":enable_sycl": "False",
    },
)

#######################################################
# Enable ROCm support flags

bool_flag(
    name = "enable_rocm",
    build_setting_default = False,
)

# Enable XLA_TEST global symbol versioning
# Prevents LLVM symbol clashes between XLA's LLVM and ROCm's libLLVM.so
bool_flag(
    name = "enable_xla_test_global_symbol_version",
    build_setting_default = False,
)

config_setting(
    name = "is_rocm_enabled",
    flag_values = {
        ":enable_rocm": "True",
    },
)

config_setting(
    name = "is_rocm_disabled",
    flag_values = {
        ":enable_rocm": "False",
    },
)

#######################################################
# Sanitizers flags
string_flag(
    name = "asan_options",
    build_setting_default = "",
)
