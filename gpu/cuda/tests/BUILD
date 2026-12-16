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

load("@rules_cc//cc:defs.bzl", "cc_binary")

load(
    "@local_config_cuda//cuda:build_defs.bzl",
    "cuda_cc_test",
    "cuda_default_copts",
    "cuda_library",
)
load(
    "@local_config_nccl//:build_defs.bzl",
    "cuda_rdc_library",
)

cc_binary(
    name = "hello_world",
    srcs = [
        "hello_world.cc",
    ],
)

cuda_library(
    name = "vector_cuda",
    srcs = ["vector_cuda.cu.cc"],
    hdrs = ["vector_cuda.cu.h"],
    tags = ["cuda-only"],
)

cuda_cc_test(
    name = "vector_cuda_test",
    srcs = [
        "vector_cuda_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        ":vector_cuda",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

cuda_library(
    name = "absl_cuda",
    srcs = ["absl_cuda.cu.cc"],
    hdrs = ["absl_cuda.cu.h"],
    tags = ["cuda-only"],
    deps = [
        "@com_google_absl//absl/functional:any_invocable",
        "@com_google_absl//absl/meta:type_traits",
    ],
)

cuda_cc_test(
    name = "absl_cuda_test",
    srcs = [
        "absl_cuda_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        ":absl_cuda",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

cuda_library(
    name = "bfloat16_atomic_add_cuda",
    srcs = ["bfloat16_atomic_add_cuda.cu.cc"],
    hdrs = ["bfloat16_atomic_add_cuda.cu.h"],
    tags = ["cuda-only"],
)

cuda_cc_test(
    name = "bfloat16_atomic_add_cuda_test",
    srcs = [
        "bfloat16_atomic_add_cuda_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        ":bfloat16_atomic_add_cuda",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

cuda_rdc_library(
    name = "rdc_cuda",
    srcs = [
        "rdc_cuda.cu.cc",
        "rdc_cuda_device.cu.cc",
    ],
    tags = ["cuda-only"],
)

cuda_cc_test(
    name = "rdc_cuda_test",
    srcs = [
        "rdc_cuda_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        ":rdc_cuda",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

#############################################
# Tests Suite
test_suite(
    name = "all",
    tests = [
        ":absl_cuda_test",
        ":bfloat16_atomic_add_cuda_test",
        ":rdc_cuda_test",
        ":vector_cuda_test",
    ],
)

cuda_cc_test(
    name = "cudnn_test",
    srcs = [
        "cudnn_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        "@cuda_cudnn//:cudnn",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

cuda_cc_test(
    name = "nvrtc_test",
    srcs = [
        "nvrtc_test.cc",
    ],
    tags = [
        "cuda-only",
        "gpu",
    ],
    deps = [
        "@cuda_nvrtc//:nvrtc",
        "@local_config_cuda//cuda:cuda_driver",
        "@cuda_cudart//:cudart",
        "@gtest//:gtest_main",
        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
    ],
)

#cc_binary(
#    name = "vector_cuda_binary",
#    srcs = [
#        "vector_cuda_binary.cc",
#    ],
#    copts = [
#        "-x",
#        "cuda",
#        "-DGOOGLE_CUDA=1",
#        "--no-cuda-include-ptx=all",
#        "--cuda-feature=+ptx83",
#        "--cuda-gpu-arch=sm_50",
#        "--cuda-gpu-arch=sm_60",
#        "--cuda-gpu-arch=sm_70",
#        "--cuda-gpu-arch=sm_80",
#        "--cuda-include-ptx=sm_90",
#        "--cuda-gpu-arch=sm_90",
#        "-Xcuda-fatbinary",
#        "--compress-all",
#    ],
#    tags = [
#        "cuda-only",
#        "gpu",
#    ],
#    deps = [
#        ":vector_cuda",
#        "@cuda_cudart//:cudart",
#        "@local_config_cuda//cuda:implicit_cuda_headers_dependency",
#    ],
#)
