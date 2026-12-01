
#############################################
# Sanitizers
# TODO: Add one more test with feature '-asan'
load("@rules_cc//cc:defs.bzl", "cc_test")
load("@rules_python//python:defs.bzl", "py_test")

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

# Verifies that //cc/sanitizers:sanitizer_wrapper LD_PRELOADs the right
# dynamic sanitizer runtime (and only when one is actually linked
# dynamically). See preload_test.py and the CI workflows, which run this
# once per {asan,tsan} x {static,dynamic} combination with the matching
# EXPECT_SANITIZER/EXPECT_DYNAMIC --test_env.
py_test(
    name = "preload_test",
    srcs = ["preload_test.py"],
    main = "preload_test.py",
)
