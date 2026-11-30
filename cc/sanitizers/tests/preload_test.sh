#!/bin/sh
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
#
# Verifies the LD_PRELOAD behavior of //cc/sanitizers:sanitizer_wrapper,
# which this test runs under (via --run_under, set by the "asan"/"tsan"
# configs). The expectation is passed in via --test_env, since it depends on
# which config invoked this test:
#   EXPECT_SANITIZER=asan|tsan  which sanitizer this invocation builds with
#   EXPECT_DYNAMIC=0|1          whether its runtime is linked dynamically
# Without both set, this is a no-op so a plain `bazel test :all` (with no
# sanitizer config active) doesn't fail.
set -eu

sanitizer="${EXPECT_SANITIZER:-}"
dynamic="${EXPECT_DYNAMIC:-}"
if [ -z "${sanitizer}" ] || [ -z "${dynamic}" ]; then
  echo "SKIP: EXPECT_SANITIZER/EXPECT_DYNAMIC not set, nothing to check"
  exit 0
fi

preload="${LD_PRELOAD:-}"

if [ "${dynamic}" = "0" ]; then
  if [ -n "${preload}" ]; then
    echo "FAIL: expected LD_PRELOAD to be unset for a static ${sanitizer} runtime, got: ${preload}" >&2
    exit 1
  fi
  echo "OK: LD_PRELOAD correctly unset for a static ${sanitizer} runtime"
  exit 0
fi

case "${preload}" in
  *"libclang_rt.${sanitizer}.so"*) ;;
  *)
    echo "FAIL: expected LD_PRELOAD to contain libclang_rt.${sanitizer}.so, got: ${preload:-<unset>}" >&2
    exit 1
    ;;
esac

other="tsan"
[ "${sanitizer}" = "tsan" ] && other="asan"
case "${preload}" in
  *"libclang_rt.${other}.so"*)
    echo "FAIL: LD_PRELOAD unexpectedly also contains the ${other} runtime: ${preload}" >&2
    exit 1
    ;;
esac

echo "OK: LD_PRELOAD=${preload}"
