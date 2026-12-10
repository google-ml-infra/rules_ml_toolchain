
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
# ignorelists ignorelist_test.cc, so under --config=asan this test only
# passes when run with
# --@rules_ml_toolchain//common:sanitizers_compile_ignorelist=//cc/sanitizers/tests:ignorelist.txt
# (ASan is prevented from instrumenting the use-after-free, so it doesn't
# crash). Without that override, ASan does instrument it and this test
# fails -- verify that by running it without the override if this test is
# ever changed.
exports_files(
    ["ignorelist.txt"],
    visibility = ["//visibility:public"],
)

cc_test(
    name = "ignorelist_test",
    srcs = ["ignorelist_test.cc"],
    deps = [
        "@gtest//:gtest_main",
    ],
    tags = [
        "notsan",
    ],
)
