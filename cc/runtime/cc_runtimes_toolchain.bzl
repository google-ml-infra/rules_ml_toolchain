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

"""Rule providing a @bazel_tools//tools/cpp:cc_runtimes_toolchain_type toolchain."""

load("@rules_cc//cc:defs.bzl", "CcInfo")

CcRuntimesInfo = provider(
    doc = "Information about runtime libraries to link into C++ targets.",
    fields = {
        "runtimes": "List of CcInfo-providing targets to link and stage at runtime.",
        "copts": "List of compiler flags required alongside these runtimes.",
    },
)

def _cc_runtimes_toolchain_impl(ctx):
    # Keep exec-configuration build tools (e.g. protoc) statically linked and
    # self-contained by returning empty runtimes in tool configurations, while
    # still exposing shared_lib for libcxx_shared_runtime.
    runtimes = [] if ctx.configuration.is_tool_configuration() else ctx.attr.runtimes
    return [
        platform_common.ToolchainInfo(
            cc_runtimes_info = CcRuntimesInfo(
                runtimes = runtimes,
                copts = [],
            ),
            shared_lib = depset(transitive = [t[DefaultInfo].files for t in ctx.attr.runtimes]),
        ),
    ]

cc_runtimes_toolchain = rule(
    implementation = _cc_runtimes_toolchain_impl,
    attrs = {
        "runtimes": attr.label_list(
            providers = [CcInfo],
            doc = "CcInfo-providing runtime library targets to link into C++ targets.",
        ),
    },
    doc = """Provides a @bazel_tools//tools/cpp:cc_runtimes_toolchain_type toolchain
supplying runtime libraries (such as libc++_hermetic.so.X) to C++ rules.
""",
)
