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

load("@com_google_protobuf//bazel:cc_proto_library.bzl", "cc_proto_library")
load("@pybind11_bazel//:build_defs.bzl", "pybind_extension")
load(
    "@rules_cc//cc:defs.bzl",
    "cc_binary",
    "cc_import",
    "cc_library",
    "cc_test",
)
load("@rules_proto//proto:defs.bzl", "proto_library")
load("@rules_python//python:defs.bzl", "py_binary", "py_library", "py_test")

#############################################
# C
cc_binary(
    name = "hello_world_c",
    srcs = ["hello_world.c"],
)

#############################################
# C++
cc_binary(
    name = "hello_world",
    srcs = ["hello_world.cc"],
)

cc_test(
    name = "hello_world_test",
    srcs = ["hello_world_test.cc"],
    deps = [
        "@gtest//:gtest_main",
    ],
)

#############################################
# C++ modules

# Binary with library example
cc_library(
    name = "hello_module",
    features = [
        "c++20",
        "cpp_modules",
    ],
    module_interfaces = ["hello_module.cppm"],
    tags = ["cpp_modules"],
)

cc_binary(
    name = "hello_module_main",
    srcs = ["hello_module_main.cc"],
    features = [
        "c++20",
        "cpp_modules",
    ],
    tags = ["cpp_modules"],
    deps = [":hello_module"],
)

# Tests
cc_library(
    name = "utils_module",
    # The c++20 feature can be added as --features=c++20 when the tests run
    features = [
        "c++20",
        "cpp_modules",
    ],
    module_interfaces = ["utils_module.cppm"],
    tags = ["cpp_modules"],
    deps = [
        "@com_google_absl//absl/algorithm:container",
        "@com_google_absl//absl/container:flat_hash_map",
        "@com_google_absl//absl/container:flat_hash_set",
        "@com_google_absl//absl/strings",
    ],
)

cc_test(
    name = "utils_module_test",
    srcs = ["utils_module_test.cc"],
    # The c++20 feature can be added as --features=c++20 when the tests run
    features = [
        "c++20",
        "cpp_modules",
    ],
    tags = ["cpp_modules"],
    deps = [
        ":utils_module",
        "@gtest//:gtest_main",
    ],
)

#############################################
# Test compiler Builtins
cc_test(
    name = "builtins_test",
    srcs = ["builtins_test.cc"],
    deps = [
        "@gtest//:gtest_main",
    ],
)

#############################################
# C++ library
cc_library(
    name = "echo",
    srcs = ["echo.cc"],
    hdrs = ["echo.h"],
    features = ["windows_export_all_symbols"],
    alwayslink = True,
)

cc_binary(
    name = "echo_dynamic",
    features = ["windows_export_all_symbols"],
    linkshared = True,
    deps = [":echo"],
)

filegroup(
    name = "echo_dynamic_if_lib",
    srcs = [":echo_dynamic"],
    output_group = "interface_library",
)

cc_import(
    name = "echo_import",
    hdrs = ["echo.h"],
    interface_library = select({
        "@platforms//os:windows": ":echo_dynamic_if_lib",
        "//conditions:default": None,
    }),
    shared_library = ":echo_dynamic",
)

cc_binary(
    name = "echoclient",
    srcs = [
        "echoclient.cc",
        ":echo_dynamic",
    ],
    deps = [":echo_import"],
)

cc_test(
    name = "echoclient_test",
    srcs = [
        "echoclient_test.cc",
        ":echo_dynamic",
    ],
    deps = [
        ":echo_import",
        "@gtest//:gtest_main",
    ],
)

#############################################
# C++ and Google Protobuf
proto_library(
    name = "protobuf_hello",
    srcs = ["protobuf_hello.proto"],
    visibility = ["//visibility:public"],
)

cc_proto_library(
    name = "protobuf_hello_lib",
    visibility = ["//visibility:public"],
    deps = [":protobuf_hello"],
)

cc_binary(
    name = "protobuf",
    srcs = ["protobuf.cc"],
    deps = [
        ":protobuf_hello_lib",
        "@com_google_protobuf//:protobuf",
    ],
)

cc_test(
    name = "protobuf_test",
    srcs = ["protobuf_test.cc"],
    deps = [
        ":protobuf_hello_lib",
        "@gtest//:gtest_main",
    ],
)

#############################################
# C++ and Abseil
cc_binary(
    name = "absl",
    srcs = ["absl.cc"],
    deps = [
        "@com_google_absl//absl/algorithm:container",
        "@com_google_absl//absl/container:flat_hash_map",
        "@com_google_absl//absl/container:flat_hash_set",
        "@com_google_absl//absl/strings",
    ],
)

cc_test(
    name = "absl_test",
    srcs = ["absl_test.cc"],
    deps = [
        "@com_google_absl//absl/algorithm:container",
        "@com_google_absl//absl/container:flat_hash_map",
        "@com_google_absl//absl/container:flat_hash_set",
        "@com_google_absl//absl/strings",
        "@gtest//:gtest_main",
    ],
)

#############################################
# Hermetic CC Toolchain Ultimate Test

# Execution platform rules
cc_binary(
    name = "protogen",
    srcs = ["protogen.cc"],
    linkshared = True,
    deps = [
        "@com_google_protobuf//:protobuf",
        "@pybind11",
    ],
)

genrule(
    name = "protogen_so",
    srcs = [":protogen"],
    outs = ["protogen.so"],
    cmd = "cp $(location :protogen) $@",
)

genrule(
    name = "protogen_pyd",
    srcs = [":protogen"],
    outs = ["protogen.pyd"],
    cmd = "cp $(location :protogen) $@",
    cmd_bat = "copy /Y \"$(location :protogen)\" \"$@\" >NUL",
)

py_binary(
    name = "protogen_tool",
    srcs = ["protogen_tool.py"],
    data = select({
        "@platforms//os:windows": [":protogen.pyd"],
        "//conditions:default": [":protogen.so"],
    }),
    main = "protogen_tool.py",
)

genrule(
    name = "my_proto",
    outs = [
        "my.proto",
    ],
    cmd = "$(execpath :protogen_tool) -f $@",
    cmd_bat = "$(execpath :protogen_tool) -f $@",
    tools = [":protogen_tool"],
)

proto_library(
    name = "my_proto_library",
    srcs = [":my_proto"],
)

# Target platform rules
cc_proto_library(
    name = "my_proto_library_cc",
    deps = [":my_proto_library"],
)

cc_binary(
    name = "protoclient.so",
    srcs = ["protoclient.cc"],
    linkshared = True,
    linkstatic = True,
    deps = [
        ":my_proto_library_cc",
        "@com_google_protobuf//:protobuf",
        "@pybind11",
    ],
)

genrule(
    name = "protoclient_pyd",
    srcs = [":protoclient.so"],
    outs = ["protoclient.pyd"],
    cmd = "cp $(location :protoclient.so) $@",
    cmd_bat = "copy /Y \"$(location :protoclient.so)\" \"$@\" >NUL",
)

alias(
    name = "protoclient",
    actual = select({
        "@platforms//os:windows": ":protoclient.pyd",
        "//conditions:default": ":protoclient.so",
    }),
)

py_binary(
    name = "protoclient_tool",
    srcs = ["protoclient_tool.py"],
    data = select({
        "@platforms//os:windows": [":protoclient.pyd"],
        "//conditions:default": [":protoclient.so"],
    }),
    deps = [],
)

py_test(
    name = "protoclient_tool_test",
    srcs = ["protoclient_tool_test.py"],
    data = select({
        "@platforms//os:windows": [":protoclient.pyd"],
        "//conditions:default": [":protoclient.so"],
    }),
    deps = [],
)

#############################################
# OpenMP
cc_test(
    name = "openmp_test",
    srcs = ["openmp_test.cc"],
    linkopts = [
        "-fopenmp",
    ],
    deps = [
        "//cc/sysroots:openmp",
        "@gtest//:gtest_main",
    ],
)

#############################################
# Tests Suite
test_suite(
    name = "all",
    tests = [
        ":absl_test",
        ":builtins_test",
        ":echoclient_test",
        ":hello_world_test",
        ":protobuf_test",
        ":protoclient_tool_test",
        #":openmp_test",
    ],
)
