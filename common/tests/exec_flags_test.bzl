# Copyright 2027 Google LLC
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

"""Analysis test for flags that must propagate to the exec configuration."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")

# Non-default values, to tell a propagated flag from one that was reset.
_FLAG_VALUES = {
    "enable_hermetic_cc": False,
    "static_libcxx": False,
    "stdlib": "libc++",
}

ExecFlagsInfo = provider(
    "Flag values as seen in the exec configuration.",
    fields = {"values": "Dictionary of flag name to value."},
)

def _exec_flags_impl(ctx):
    return [ExecFlagsInfo(values = {
        name: getattr(ctx.attr, name)[BuildSettingInfo].value
        for name in _FLAG_VALUES
    })]

exec_flags = rule(
    implementation = _exec_flags_impl,
    attrs = {
        name: attr.label(
            cfg = "exec",
            mandatory = True,
            providers = [BuildSettingInfo],
        )
        for name in _FLAG_VALUES
    },
)

def _exec_flags_test_impl(ctx):
    env = analysistest.begin(ctx)
    values = analysistest.target_under_test(env)[ExecFlagsInfo].values
    for name, expected in _FLAG_VALUES.items():
        asserts.equals(env, expected, values[name], "//common:%s in the exec configuration" % name)
    return analysistest.end(env)

exec_flags_test = analysistest.make(
    _exec_flags_test_impl,
    config_settings = {
        str(Label("//common:" + name)): value
        for name, value in _FLAG_VALUES.items()
    },
)
