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

"""Analysis test verifying //common:sanitizers_compile_ignorelist is actually
passed to clang as a '-fsanitize-ignorelist=' compiler flag, instead of
relying on sanitizers catching (or failing to catch) a bug at runtime."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@rules_cc//cc:cc_toolchain_config_lib.bzl", "FeatureInfo")

_IGNORELIST_FLAG_PREFIX = "-fsanitize-ignorelist="

def _ignorelist_compiler_flag(feature_info):
    """Returns the path passed to the feature's '-fsanitize-ignorelist=' flag, if any."""
    for flag_set in feature_info.flag_sets:
        for flag_group in flag_set.flag_groups:
            for flag in flag_group.flags:
                if flag.startswith(_IGNORELIST_FLAG_PREFIX):
                    return flag[len(_IGNORELIST_FLAG_PREFIX):]
    return None

def _ignorelist_flags_test_impl(ctx):
    env = analysistest.begin(ctx)
    feature_info = analysistest.target_under_test(env)[FeatureInfo]

    ignorelist_path = _ignorelist_compiler_flag(feature_info)
    asserts.true(
        env,
        ignorelist_path != None,
        "expected a '-fsanitize-ignorelist=' compiler flag, found none",
    )
    if ignorelist_path:
        asserts.true(
            env,
            ignorelist_path.endswith(ctx.attr.expected_ignorelist_suffix),
            "expected '-fsanitize-ignorelist=' to point at a file ending " +
            "with '%s', got '%s'" % (ctx.attr.expected_ignorelist_suffix, ignorelist_path),
        )

    return analysistest.end(env)

# Overrides //common:sanitizers_compile_ignorelist so the test can assert
# clang is invoked with that override, not the default empty ignorelist.
ignorelist_override_flags_test = analysistest.make(
    _ignorelist_flags_test_impl,
    attrs = {
        "expected_ignorelist_suffix": attr.string(mandatory = True),
    },
    config_settings = {
        # A bare "//common:..." string here would be resolved relative to
        # wherever bazel_skylib's analysistest.bzl itself lives, not this
        # repo -- use Label() so it resolves relative to this .bzl file.
        str(Label("//common:sanitizers_compile_ignorelist")): str(Label("//cc/sanitizers/tests:ignorelist.txt")),
    },
)
