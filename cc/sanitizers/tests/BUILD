
#############################################
# Sanitizers
# TODO: Add one more test with feature '-asan'
load("@rules_cc//cc:defs.bzl", "cc_test")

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

# Regression test for //common:sanitizers_compile_ignorelist: ignorelist.txt
# ignorelists asan_test.cc, so SkipsSanitizationWhenIgnorelisted (above) only
# passes when asan_test is run with
# --@rules_ml_toolchain//common:sanitizers_compile_ignorelist=//cc/sanitizers/tests:ignorelist.txt
# and --test_filter=SanitizersTest.SkipsSanitizationWhenIgnorelisted (ASan is
# prevented from instrumenting the use-after-free, so it doesn't crash).
# Without that override, ASan does instrument it and that test case fails
# instead -- which is why every other invocation of asan_test (without the
# override) filters it out via --test_filter=SanitizersTest.SanitizersTest.
exports_files(
    ["ignorelist.txt"],
    visibility = ["//visibility:public"],
)
