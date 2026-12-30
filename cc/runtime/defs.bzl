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

"""Rules for providing shared C++ runtime libraries via cc_runtimes_toolchain_type."""

load("@bazel_tools//tools/cpp:toolchain_utils.bzl", "find_cpp_toolchain", "use_cpp_toolchain")
load("@rules_cc//cc:defs.bzl", "CcInfo", "cc_common")

CcRuntimesInfo = provider(
    doc = "Information about runtime libraries to link into C++ targets.",
    fields = {
        "runtimes": "List of CcInfo-providing targets to link and stage at runtime.",
        "copts": "List of compiler flags required alongside these runtimes.",
    },
)

def _is_shared_library(file):
    return file.basename.endswith(".so") or ".so." in file.basename

def _runtime_libs_impl(ctx):
    cc_toolchain = find_cpp_toolchain(ctx)
    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )

    # Expose only dynamic_library (no static_library/pic_static_library) so
    # rules_cc links each shared library, emits its _solib_* RPATH, and stages
    # it into *.runfiles even when linkstatic = True or --dynamic_mode=off.
    # Place symlinks directly at _solib_<cpu>/<soname> rather than a mangled
    # subdirectory to keep RPATHs clean. Filter to shared objects because
    # targets like rt_asan/rt_tsan also bundle static archives (.a, .a.syms).
    libraries_to_link = [
        cc_common.create_library_to_link(
            actions = ctx.actions,
            feature_configuration = feature_configuration,
            cc_toolchain = cc_toolchain,
            dynamic_library = so_file,
            dynamic_library_symlink_path = so_file.basename,
        )
        for so_file in ctx.files.shared_libraries
        if _is_shared_library(so_file)
    ]
    linker_input = cc_common.create_linker_input(
        owner = ctx.label,
        libraries = depset(libraries_to_link),
    )
    linking_context = cc_common.create_linking_context(
        linker_inputs = depset([linker_input]),
    )
    return [
        CcInfo(linking_context = linking_context),
        DefaultInfo(files = depset([lib.dynamic_library for lib in libraries_to_link])),
    ]

runtime_libs = rule(
    implementation = _runtime_libs_impl,
    attrs = {
        "shared_libraries": attr.label_list(
            mandatory = True,
            allow_files = True,
            doc = "Targets providing shared runtime libraries (e.g. hermetic_libcxx_so, rt_asan, rt_tsan).",
        ),
    },
    toolchains = use_cpp_toolchain(),
    fragments = ["cpp"],
    provides = [CcInfo, DefaultInfo],
    doc = """Wraps shared library outputs into CcInfo and DefaultInfo without
depending on @bazel_tools//tools/cpp:cc_runtimes_toolchain_type, avoiding
toolchain dependency cycles.
""",
)

def _cc_runtime_toolchain_impl(ctx):
    # Keep build-time host tools (e.g. protoc) statically linked and
    # self-contained by returning empty runtimes in tool configurations, while
    # still exposing shared_lib for libcxx_shared_runtime.
    # Order extra runtimes (e.g. sanitizers) before libcxx_runtime so sanitizer
    # interceptors appear earlier in linker inputs.
    all_runtimes = list(ctx.attr.runtimes)
    if ctx.attr.libcxx_runtime:
        all_runtimes.append(ctx.attr.libcxx_runtime)
    runtimes = [] if ctx.configuration.is_tool_configuration() else all_runtimes
    shared_lib = ctx.attr.libcxx_runtime[DefaultInfo].files if ctx.attr.libcxx_runtime else depset()
    return [
        platform_common.ToolchainInfo(
            cc_runtimes_info = CcRuntimesInfo(
                runtimes = runtimes,
                copts = [],
            ),
            shared_lib = shared_lib,
        ),
    ]

cc_runtime_toolchain = rule(
    implementation = _cc_runtime_toolchain_impl,
    attrs = {
        "libcxx_runtime": attr.label(
            providers = [CcInfo],
            doc = "Optional CcInfo-providing shared libc++ runtime library target.",
        ),
        "runtimes": attr.label_list(
            providers = [CcInfo],
            doc = "Additional CcInfo-providing runtime library targets (e.g. dynamic sanitizers) to link into C++ targets.",
        ),
    },
    doc = """Provides a @bazel_tools//tools/cpp:cc_runtimes_toolchain_type toolchain
supplying runtime libraries (such as libc++_hermetic.so.X and dynamic sanitizer
runtimes) to C++ rules.
""",
)
