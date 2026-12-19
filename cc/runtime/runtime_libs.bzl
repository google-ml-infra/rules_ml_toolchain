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

"""Rule wrapping shared libraries into CcInfo for cc_runtimes_toolchain."""

load("@bazel_tools//tools/cpp:toolchain_utils.bzl", "find_cpp_toolchain", "use_cpp_toolchain")
load("@rules_cc//cc:defs.bzl", "CcInfo", "cc_common")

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
    # Use dynamic_library_symlink_path = so_file.basename so the symlink is
    # placed directly at _solib_<cpu>/<soname> rather than inside a mangled
    # subdirectory, keeping RPATHs clean and compatible with tools that scan
    # _solib_* directories.
    libraries_to_link = [
        cc_common.create_library_to_link(
            actions = ctx.actions,
            feature_configuration = feature_configuration,
            cc_toolchain = cc_toolchain,
            dynamic_library = so_file,
            dynamic_library_symlink_path = so_file.basename,
        )
        for so_file in ctx.files.shared_libraries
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
            doc = "Shared library targets (e.g. hermetic_libcxx_so) to wrap as dynamic runtime libraries.",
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
