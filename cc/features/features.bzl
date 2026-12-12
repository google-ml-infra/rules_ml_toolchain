load(
    "@rules_cc//cc:action_names.bzl",
    "ACTION_NAMES",
)
load(
    "@rules_cc//cc:cc_toolchain_config_lib.bzl",
    "FeatureInfo",
    "env_entry",
    "env_set",
    "feature",
    "flag_group",
    "flag_set",
    _feature = "feature",
)

ALL_COMPILE_ACTIONS = [
    ACTION_NAMES.c_compile,
    ACTION_NAMES.cpp_compile,
    ACTION_NAMES.linkstamp_compile,
    ACTION_NAMES.assemble,
    ACTION_NAMES.preprocess_assemble,
    ACTION_NAMES.cpp_header_parsing,
    ACTION_NAMES.cpp_module_compile,
    ACTION_NAMES.cpp_module_codegen,
    ACTION_NAMES.cpp_module_deps_scanning,
    ACTION_NAMES.cpp20_module_compile,
    ACTION_NAMES.cpp20_module_codegen,
    ACTION_NAMES.clif_match,
    ACTION_NAMES.lto_backend,
]

def _compiler_input_feature_impl(ctx):
    flag_sets = [
        flag_set(
            actions = [
                ACTION_NAMES.assemble,
                ACTION_NAMES.preprocess_assemble,
                ACTION_NAMES.linkstamp_compile,
                ACTION_NAMES.c_compile,
                ACTION_NAMES.cpp_compile,
                ACTION_NAMES.cpp_module_compile,
                ACTION_NAMES.cpp_module_codegen,
                ACTION_NAMES.cpp_module_deps_scanning,
                ACTION_NAMES.cpp20_module_compile,
                ACTION_NAMES.cpp20_module_codegen,
                ACTION_NAMES.objc_compile,
                ACTION_NAMES.objcpp_compile,
                ACTION_NAMES.lto_backend,
            ],
            flag_groups = [
                flag_group(
                    flags = ["-c", "%{source_file}"],
                    expand_if_available = "source_file",
                ),
            ],
        ),
        flag_set(
            actions = [
                ACTION_NAMES.cpp_header_parsing,
            ],
            flag_groups = [
                flag_group(
                    flags = ["%{source_file}"],
                    expand_if_available = "source_file",
                ),
            ],
        ),
    ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
        ),
    ]

compiler_input_feature = rule(
    _compiler_input_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.string_list(),
    },
    provides = [FeatureInfo],
)

def _compiler_output_feature_impl(ctx):
    flag_sets = [
        flag_set(
            actions = [
                ACTION_NAMES.assemble,
                ACTION_NAMES.preprocess_assemble,
                ACTION_NAMES.linkstamp_compile,
                ACTION_NAMES.c_compile,
                ACTION_NAMES.cpp_compile,
                ACTION_NAMES.cpp_header_parsing,
                ACTION_NAMES.cpp_module_compile,
                ACTION_NAMES.cpp_module_codegen,
                ACTION_NAMES.cpp_module_deps_scanning,
                ACTION_NAMES.cpp20_module_compile,
                ACTION_NAMES.cpp20_module_codegen,
                ACTION_NAMES.objc_compile,
                ACTION_NAMES.objcpp_compile,
                ACTION_NAMES.lto_backend,
            ],
            flag_groups = [
                flag_group(
                    flags = ["-S"],
                    expand_if_available = "output_assembly_file",
                ),
                flag_group(
                    flags = ["-E"],
                    expand_if_available = "output_preprocess_file",
                ),
                flag_group(
                    flags = ["-o", "%{output_file}"],
                    expand_if_available = "output_file",
                ),
            ],
        ),
    ]

    env_sets = [
        env_set(
            actions = [
                ACTION_NAMES.cpp_module_deps_scanning,
            ],
            env_entries = [
                env_entry(
                    key = "DEPS_SCANNER_OUTPUT_FILE",
                    value = "%{output_file}",
                    expand_if_available = "output_file",
                ),
            ],
        ),
    ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
            env_sets = env_sets,
        ),
    ]

compiler_output_feature = rule(
    _compiler_output_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.string_list(),
    },
    provides = [FeatureInfo],
)

def _user_compile_feature_impl(ctx):
    flag_sets = [
        flag_set(
            actions = ALL_COMPILE_ACTIONS,
            flag_groups = [
                flag_group(
                    flags = ["%{user_compile_flags}"],
                    iterate_over = "user_compile_flags",
                    expand_if_available = "user_compile_flags",
                ),
            ],
        ),
    ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
        ),
    ]

user_compile_feature = rule(
    _user_compile_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.string_list(),
    },
    provides = [FeatureInfo],
)

def _include_paths_feature_impl(ctx):
    flag_sets = [
        flag_set(
            actions = [
                ACTION_NAMES.preprocess_assemble,
                ACTION_NAMES.linkstamp_compile,
                ACTION_NAMES.c_compile,
                ACTION_NAMES.cpp_compile,
                ACTION_NAMES.cpp_header_parsing,
                ACTION_NAMES.cpp_module_compile,
                ACTION_NAMES.cpp_module_deps_scanning,
                ACTION_NAMES.cpp20_module_compile,
                ACTION_NAMES.clif_match,
                ACTION_NAMES.objc_compile,
                ACTION_NAMES.objcpp_compile,
            ],
            flag_groups = [
                flag_group(
                    flags = ["-iquote", "%{quote_include_paths}"],
                    iterate_over = "quote_include_paths",
                ),
                flag_group(
                    flags = ["-I%{include_paths}"],
                    iterate_over = "include_paths",
                ),
                flag_group(
                    flags = ["-isystem", "%{system_include_paths}"],
                    iterate_over = "system_include_paths",
                ),
            ],
        ),
    ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
        ),
    ]

include_paths_feature = rule(
    _include_paths_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.string_list(),
    },
    provides = [FeatureInfo],
)

def _external_include_paths_feature_impl(ctx):
    flag_sets = [
        flag_set(
            actions = [
                ACTION_NAMES.preprocess_assemble,
                ACTION_NAMES.linkstamp_compile,
                ACTION_NAMES.c_compile,
                ACTION_NAMES.cpp_compile,
                ACTION_NAMES.cpp_header_parsing,
                ACTION_NAMES.cpp_module_compile,
                ACTION_NAMES.cpp_module_deps_scanning,
                ACTION_NAMES.cpp20_module_compile,
                ACTION_NAMES.cpp20_module_codegen,
                ACTION_NAMES.clif_match,
                ACTION_NAMES.objc_compile,
                ACTION_NAMES.objcpp_compile,
            ],
            flag_groups = [
                flag_group(
                    flags = ["-isystem", "%{external_include_paths}"],
                    iterate_over = "external_include_paths",
                    expand_if_available = "external_include_paths",
                ),
            ],
        ),
    ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
        ),
    ]

external_include_paths_feature = rule(
    _external_include_paths_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.string_list(),
    },
    provides = [FeatureInfo],
)

def _libcxx_feature_impl(ctx):
    if ctx.attr.static_libcxx or ctx.configuration.is_tool_configuration():
        flag_sets = [
            # For executables (e.g., cudnn_test, cc_test, cc_binary):
            # Hide all static C++ runtime archives from .dynsym so they never
            # collide with prebuilt libstdc++.so.6 libraries (e.g., libcudnn_*.so.9).
            flag_set(
                actions = [
                    ACTION_NAMES.cpp_link_executable,
                    ACTION_NAMES.lto_index_for_executable,
                ],
                flag_groups = [
                    flag_group(
                        flags = [
                            "-stdlib=libc++",
                            "-Wl,--exclude-libs,libc++.a:libc++abi.a",
                        ],
                    ),
                ],
            ),
            # For transitively linked cc_library shared objects (e.g., _solib_*/lib*.so in dynamic cc_test):
            # Hide static libc++abi.a to avoid __cxa_* collisions with
            # libstdc++.so.6, while keeping libc++.a (std::__1::*) visible so all DSOs
            # coalesce onto a single shared std::__1 runtime instance.
            flag_set(
                actions = [
                    ACTION_NAMES.cpp_link_nodeps_dynamic_library,
                    ACTION_NAMES.lto_index_for_nodeps_dynamic_library,
                ],
                flag_groups = [
                    flag_group(
                        flags = [
                            "-stdlib=libc++",
                            "-Wl,--exclude-libs,libc++abi.a",
                        ],
                    ),
                ],
            ),
            # For shared libraries (e.g., libtensorflow_framework.so.2, _pywrap_*.so):
            # Keep libc++.a and libc++abi.a together for cross-DSO C++ exception handling.
            flag_set(
                actions = [
                    ACTION_NAMES.cpp_link_dynamic_library,
                    ACTION_NAMES.lto_index_for_dynamic_library,
                ],
                flag_groups = [
                    flag_group(
                        flags = [
                            "-stdlib=libc++",
                        ],
                    ),
                ],
            ),
        ]
    else:
        # Dynamic libc++ links against the private-versioned combined shared
        # library (libc++_hermetic.so.X), so static archive --exclude-libs flags do not apply.
        # Include $ORIGIN in the rpath so linkstatic executables and shared
        # libraries (e.g., Python extensions) automatically locate a co-located
        # libc++_hermetic.so.X without requiring per-target linkopts.
        flag_sets = [
            flag_set(
                actions = [
                    ACTION_NAMES.cpp_link_executable,
                    ACTION_NAMES.cpp_link_dynamic_library,
                    ACTION_NAMES.cpp_link_nodeps_dynamic_library,
                    ACTION_NAMES.lto_index_for_executable,
                    ACTION_NAMES.lto_index_for_dynamic_library,
                    ACTION_NAMES.lto_index_for_nodeps_dynamic_library,
                ],
                flag_groups = [
                    flag_group(
                        flags = [
                            "-stdlib=libc++",
                            "-Wl,-rpath,$ORIGIN",
                        ],
                    ),
                ],
            ),
        ]

    return [
        feature(
            name = ctx.label.name,
            enabled = ctx.attr.enabled,
            provides = ctx.attr.provides,
            implies = [target.label.name for target in ctx.attr.implies],
            flag_sets = flag_sets,
        ),
    ]

libcxx_feature = rule(
    _libcxx_feature_impl,
    attrs = {
        "enabled": attr.bool(default = False),
        "static_libcxx": attr.bool(default = True),
        "provides": attr.string_list(),
        "requires": attr.string_list(),
        "implies": attr.label_list(),
    },
    provides = [FeatureInfo],
)

def _target_only_cc_feature_impl(ctx):
    return [
        feature(
            name = ctx.label.name,
            enabled = not ctx.configuration.is_tool_configuration(),
        ),
    ]

target_only_cc_feature = rule(
    _target_only_cc_feature_impl,
    provides = [FeatureInfo],
    doc = "C++ toolchain feature enabled by default in target configurations " +
          "and defined (disabled by default) in exec/tool configurations.",
)
