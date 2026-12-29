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

load("@bazel_skylib//rules:build_test.bzl", "build_test")
load("@rules_cc//cc:defs.bzl", "cc_binary", "cc_test")
load(
    "@config_rocm_hipcc//rocm:build_defs.bzl",
    "rocm_cc_test",
    "rocm_library",
)

rocm_library(
    name = "vector_hip",
    srcs = ["vector_hip.hip.cc"],
    hdrs = ["vector_hip.hip.h"],
    tags = ["rocm-only"],
    deps = ["@config_rocm_hipcc//rocm:hip_runtime"],
)

rocm_cc_test(
    name = "vector_hip_test",
    srcs = [
        "vector_hip_test.cc",
    ],
    tags = [
        "gpu",
        "manual",  # Requires actual GPU hardware - run manually only
        "rocm-only",
    ],
    deps = [
        ":vector_hip",
        "@gtest//:gtest_main",
    ],
)

build_test(
    name = "vector_hip_build_test",
    targets = [":vector_hip_test"],
)

# Regression test for the exclude_libstdcxx_fs toolchain feature: symbols from
# the GCC 8 sysroot's static libstdc++fs.a must not leak into .dynsym.
cc_binary(
    name = "libfs_user.so",
    srcs = ["fs_user.cc"],
    linkshared = True,
    tags = ["rocm-only"],
)

cc_test(
    name = "exclude_libstdcxx_fs_test",
    srcs = ["exclude_libstdcxx_fs_test.cc"],
    data = [":libfs_user.so"],
    linkopts = ["-ldl"],
    tags = ["rocm-only"],
    deps = ["@gtest//:gtest_main"],
)

test_suite(
    name = "all",
    tests = [
        ":exclude_libstdcxx_fs_test",
        ":vector_hip_build_test",  # CI runs build test only
    ],
)
