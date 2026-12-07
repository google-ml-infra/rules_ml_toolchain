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

"""Macro to create a --run_under wrapper that exposes libc++_hermetic.so.1 via LD_LIBRARY_PATH."""

load("@rules_shell//shell:sh_binary.bzl", "sh_binary")

def _rlocation_path(ctx, file):
    if file.short_path.startswith("../"):
        return file.short_path[3:]
    return ctx.workspace_name + "/" + file.short_path

def _libcxx_wrapper_script_impl(ctx):
    libcxx_lib_dir = ""
    libcxx_basename = ""
    libcxx_files = ctx.files.libcxx_rt
    if libcxx_files:
        f = libcxx_files[0]
        rpath = _rlocation_path(ctx, f)
        libcxx_lib_dir = "/".join(rpath.split("/")[:-1])
        libcxx_basename = f.basename

    if ctx.attr.run_under:
        run_under_rpath = _rlocation_path(ctx, ctx.executable.run_under)
        exec_cmd = """run_under_bin=""
for root in "${{RUNFILES_DIR:-}}" "$0.runfiles" "${{TEST_SRCDIR:-}}"; do
  if [ -n "${{root}}" ] && [ -e "${{root}}/{rpath}" ]; then
    run_under_bin="${{root}}/{rpath}"
    break
  fi
done
if [ -z "${{run_under_bin}}" ] && [ -n "${{RUNFILES_MANIFEST_FILE:-}}" ] && [ -f "${{RUNFILES_MANIFEST_FILE}}" ]; then
  run_under_bin="$(awk -v key="{rpath}" '$1 == key {{ print substr($0, length($1) + 2); exit }}' "${{RUNFILES_MANIFEST_FILE}}")"
fi
if [ -z "${{run_under_bin}}" ]; then
  echo "Error: chained run_under binary '{rpath}' not found in runfiles" >&2
  exit 1
fi
exec "${{run_under_bin}}" "$@" """.format(rpath = run_under_rpath).rstrip()
    else:
        exec_cmd = 'exec "$@"'

    ctx.actions.expand_template(
        template = ctx.file.template,
        output = ctx.outputs.out,
        substitutions = {
            "{LIBCXX_LIB_DIR}": libcxx_lib_dir,
            "{LIBCXX_BASENAME}": libcxx_basename,
            "{RUN_UNDER_EXEC}": exec_cmd,
        },
        is_executable = True,
    )

    return [DefaultInfo(files = depset([ctx.outputs.out]))]

_libcxx_wrapper_script = rule(
    implementation = _libcxx_wrapper_script_impl,
    attrs = {
        "libcxx_rt": attr.label(
            default = Label("//cc/libcxx:libc++_hermetic_for_wrapper"),
            allow_files = True,
        ),
        "run_under": attr.label(
            executable = True,
            cfg = "target",
        ),
        "template": attr.label(
            default = Label("//cc/libcxx:libcxx_wrapper.sh.tpl"),
            allow_single_file = True,
        ),
    },
    outputs = {"out": "%{name}.sh"},
)

def libcxx_wrapper(
        name,
        run_under = None,
        data = [],
        tags = ["manual"],
        visibility = None):
    """Creates an sh_binary wrapper for --run_under that puts libc++_hermetic.so.1 on LD_LIBRARY_PATH.

    When dynamic libc++ is disabled (e.g. libstdc++, static_libcxx=true, or non-Linux
    targets), the wrapper is a transparent no-op (`exec "$@"`).

    Args:
        name: Name of the sh_binary wrapper target.
        run_under: Optional executable label to chain after setting LD_LIBRARY_PATH
            (e.g. parallel_gpu_execute).
        data: Optional extra data dependencies passed to the wrapper.
        tags: Tags for the wrapper target (always includes "manual" on the internal helper).
        visibility: Visibility of the generated sh_binary target.
    """
    script_name = name + "_script"
    script_tags = list(tags) if tags else []
    if "manual" not in script_tags:
        script_tags.append("manual")

    libcxx_rt = Label("//cc/libcxx:libc++_hermetic_for_wrapper")

    _libcxx_wrapper_script(
        name = script_name,
        libcxx_rt = libcxx_rt,
        run_under = run_under,
        tags = script_tags,
    )

    data_deps = [libcxx_rt] + list(data)
    if run_under:
        data_deps.append(run_under)

    sh_binary(
        name = name,
        srcs = [":" + script_name],
        data = data_deps,
        tags = tags,
        visibility = visibility,
    )
