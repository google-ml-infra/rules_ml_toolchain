#!/bin/bash
set -euo pipefail

wrapper_runfiles="${RUNFILES_DIR:-$0.runfiles}"
symbolizer=$(find -L "${wrapper_runfiles}" -path "*/llvm*/bin/llvm-symbolizer" -type f 2>/dev/null | head -n 1)

[ -z "${symbolizer}" ] && echo "Warning: llvm-symbolizer not found in runfiles" >&2

# Dynamic sanitizer builds need libclang_rt.{asan,tsan,...}.so on the loader
# path; it ships via sanitizer_rt as a runfile, automatically derived from
# llvm_symbolizer's own package -- see sanitizer_wrapper.bzl. Both of these
# are empty for a static-runtime build (the default): there's no shared
# runtime file to point at or preload, which is expected, not a warning.
sanitizer_lib_dir="{SANITIZER_LIB_DIR}"
if [ -n "${sanitizer_lib_dir}" ]; then
  export LD_LIBRARY_PATH="${wrapper_runfiles}/${sanitizer_lib_dir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
fi

# Force the dynamic sanitizer runtime (asan or tsan, whichever this build
# actually enables -- never both) to be loaded before anything else in the
# process. LD_LIBRARY_PATH above is only consulted when something actually
# requests the library; that's too late for a host process that isn't
# itself sanitizer-instrumented (e.g. a plain Python interpreter) and only
# later dlopen()s an instrumented extension module.
preload_lib="{PRELOAD_LIB}"
if [ -n "${preload_lib}" ]; then
  export LD_PRELOAD="${wrapper_runfiles}/${preload_lib}${LD_PRELOAD:+:${LD_PRELOAD}}"
fi

asan_opts="{ASAN_BASE_OPTIONS}"
[ -n "${symbolizer}" ] && asan_opts="${asan_opts:+${asan_opts}:}external_symbolizer_path=${symbolizer}"
export ASAN_OPTIONS="${ASAN_OPTIONS:-}${ASAN_OPTIONS:+:}${asan_opts}"

lsan_opts="{LSAN_BASE_OPTIONS}"
export LSAN_OPTIONS="${LSAN_OPTIONS:-}${LSAN_OPTIONS:+:}${lsan_opts}"

tsan_opts="{TSAN_BASE_OPTIONS}"
[ -n "${symbolizer}" ] && tsan_opts="${tsan_opts:+${tsan_opts}:}external_symbolizer_path=${symbolizer}"
export TSAN_OPTIONS="${TSAN_OPTIONS:-}${TSAN_OPTIONS:+:}${tsan_opts}"

echo "Sanitizer wrapper: wrapper_runfiles=${wrapper_runfiles}" >&2
echo "Sanitizer wrapper: about to execute: {RUN_UNDER_EXEC}" >&2
{RUN_UNDER_EXEC}
