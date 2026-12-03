#!/bin/bash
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

set -euo pipefail

libcxx_lib_dir="{LIBCXX_LIB_DIR}"
libcxx_basename="{LIBCXX_BASENAME}"
if [ -n "${libcxx_lib_dir}" ]; then
  resolved_dir=""
  for root in "${RUNFILES_DIR:-}" "$0.runfiles" "${TEST_SRCDIR:-}"; do
    if [ -n "${root}" ] && [ -e "${root}/${libcxx_lib_dir}/${libcxx_basename}" ]; then
      resolved_dir="$(cd "${root}/${libcxx_lib_dir}" && pwd)"
      break
    fi
  done
  if [ -z "${resolved_dir}" ] && [ -n "${RUNFILES_MANIFEST_FILE:-}" ] && [ -f "${RUNFILES_MANIFEST_FILE}" ]; then
    manifest_target="$(awk -v key="${libcxx_lib_dir}/${libcxx_basename}" '$1 == key { print substr($0, length($1) + 2); exit }' "${RUNFILES_MANIFEST_FILE}")"
    if [ -n "${manifest_target}" ]; then
      resolved_dir="$(cd "$(dirname "${manifest_target}")" && pwd)"
    fi
  fi
  if [ -n "${resolved_dir}" ]; then
    export LD_LIBRARY_PATH="${resolved_dir}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
  else
    echo "Warning: ${libcxx_basename} not found in runfiles under '${libcxx_lib_dir}'" >&2
  fi
fi

{RUN_UNDER_EXEC}
