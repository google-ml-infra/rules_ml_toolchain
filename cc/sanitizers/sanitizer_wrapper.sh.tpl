#!/bin/bash
set -euo pipefail

wrapper_runfiles="${RUNFILES_DIR:-$0.runfiles}"
symbolizer=$(find -L "${wrapper_runfiles}" -path "*/llvm*/bin/llvm-symbolizer" -type f 2>/dev/null | head -n 1)

[ -z "${symbolizer}" ] && echo "Warning: llvm-symbolizer not found in runfiles" >&2

# Dynamic sanitizer builds need libclang_rt.{asan,tsan,...}.so on the loader
# path; it ships via sanitizer_rt as a runfile (by default, automatically
# derived from llvm_symbolizer's own package -- see sanitizer_wrapper.bzl).
# The directory is resolved at analysis time from the first sanitizer_rt
# target that carries a matching runtime, so preference between e.g. a
# vendor-specific runtime and the toolchain default is controlled by
# sanitizer_rt's BUILD-declared order, not filesystem traversal order.
libcxx_lib_dir="{LIBCXX_LIB_DIR}"
libcxx_basename="{LIBCXX_BASENAME}"
if [ -n "${libcxx_lib_dir}" ]; then
  resolved_libcxx_dir=""
  for root in "${RUNFILES_DIR:-}" "$0.runfiles" "${TEST_SRCDIR:-}"; do
    if [ -n "${root}" ] && [ -e "${root}/${libcxx_lib_dir}/${libcxx_basename}" ]; then
      resolved_libcxx_dir="$(cd "${root}/${libcxx_lib_dir}" && pwd)"
      break
    fi
  done
  if [ -n "${resolved_libcxx_dir}" ]; then
    export LD_LIBRARY_PATH="${resolved_libcxx_dir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
  fi
fi

sanitizer_lib_dir="{SANITIZER_LIB_DIR}"
if [ -n "${sanitizer_lib_dir}" ]; then
  export LD_LIBRARY_PATH="${wrapper_runfiles}/${sanitizer_lib_dir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
else
  echo "Warning: sanitizer runtime libraries not found in runfiles" >&2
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
