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

"""Helper rule writing the active libcxx_symbol_version flag value to a file for tests."""

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")

def _write_symbol_version_impl(ctx):
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.write(
        output = out,
        content = ctx.attr.symbol_version[BuildSettingInfo].value + "\n",
    )
    return [DefaultInfo(files = depset([out]))]

write_symbol_version = rule(
    implementation = _write_symbol_version_impl,
    attrs = {
        "symbol_version": attr.label(
            default = Label("//common:libcxx_symbol_version"),
            providers = [BuildSettingInfo],
        ),
    },
)
