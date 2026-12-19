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

"""Helper rule writing an active string_flag value to a file for tests."""

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")

def _write_string_flag_impl(ctx):
    value = ctx.attr.flag[BuildSettingInfo].value
    if ctx.attr.llvm_version:
        value = value.replace("{LLVM_VERSION}", ctx.attr.llvm_version)
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(
        output = out,
        content = value + "\n",
    )
    return [DefaultInfo(files = depset([out]))]

write_string_flag = rule(
    implementation = _write_string_flag_impl,
    attrs = {
        "flag": attr.label(
            mandatory = True,
            providers = [BuildSettingInfo],
        ),
        "llvm_version": attr.string(
            doc = "Optional LLVM major version substituted for {LLVM_VERSION}.",
        ),
    },
)
