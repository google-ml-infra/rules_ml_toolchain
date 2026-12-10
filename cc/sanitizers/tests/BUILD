
#############################################
# Sanitizers
# TODO: Add one more test with feature '-asan'
load("@rules_cc//cc:defs.bzl", "cc_test")
load("//cc/sanitizers:features.bzl", "cc_toolchain_import_asan_feature", "cc_toolchain_import_tsan_feature")
load("//third_party/rules_cc_toolchain/features:cc_toolchain_import.bzl", "cc_toolchain_import")
load(":ignorelist_flags_test.bzl", "ignorelist_override_flags_test")

cc_test(
    name = "asan_test",
    srcs = ["asan_test.cc"],
    deps = [
        "@gtest//:gtest_main",
    ],
    tags = [
        "notsan",
    ],
    #    copts = [
    #        "-fsanitize=address",
    #    ],
    #    linkopts = [
    #        "-fsanitize=address",
    #    ],
)

cc_test(
    name = "tsan_test",
    srcs = ["tsan_test.cc"],
    deps = [
        "@gtest//:gtest_main",
    ],
    tags = [
        "noasan",
    ],
#    copts = [
#        "-fsanitize=thread",
#    ],
#    linkopts = [
#        "-fsanitize=thread",
#    ],
)

# Analysis tests for //common:sanitizers_compile_ignorelist: verify an
# override is actually passed to clang as a '-fsanitize-ignorelist=' flag,
# without relying on a sanitizer catching (or failing to catch) a bug at
# runtime.
exports_files(
    ["ignorelist.txt"],
    visibility = ["//visibility:public"],
)

# No real files needed: these feature rules only read toolchain_import's
# providers, not its contents, to build their compiler flag_sets.
cc_toolchain_import(name = "fake_toolchain_import")

cc_toolchain_import_asan_feature(
    name = "asan_feature_under_test",
    toolchain_import = ":fake_toolchain_import",
)

cc_toolchain_import_tsan_feature(
    name = "tsan_feature_under_test",
    toolchain_import = ":fake_toolchain_import",
)

ignorelist_override_flags_test(
    name = "ignorelist_asan_flags_test",
    target_under_test = ":asan_feature_under_test",
    expected_ignorelist_suffix = "cc/sanitizers/tests/ignorelist.txt",
)

ignorelist_override_flags_test(
    name = "ignorelist_tsan_flags_test",
    target_under_test = ":tsan_feature_under_test",
    expected_ignorelist_suffix = "cc/sanitizers/tests/ignorelist.txt",
)

test_suite(
    name = "ignorelist_flags_tests",
    tests = [
        ":ignorelist_asan_flags_test",
        ":ignorelist_tsan_flags_test",
    ],
)
