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
"""Verifies the LD_PRELOAD behavior of //cc/sanitizers:sanitizer_wrapper,
which this test runs under (via --run_under, set by the "asan"/"tsan"
configs). The expectation is passed in via --test_env, since it depends on
which config invoked this test:
  EXPECT_SANITIZER=asan|tsan  which sanitizer this invocation builds with
  EXPECT_DYNAMIC=0|1          whether its runtime is linked dynamically
Without both set, this is a no-op so a plain `bazel test :all` (with no
sanitizer config active) doesn't fail.
"""

import os
import sys

# The sanitizer not currently active, keyed by the active one -- its runtime
# must never show up alongside the active one's (each installs its own,
# incompatible malloc/thread interceptors).
OTHER_SANITIZER = {"asan": "tsan", "tsan": "asan"}


def _check_static(sanitizer, preload):
    if preload:
        return (
            f"expected LD_PRELOAD to be unset for a static {sanitizer} "
            f"runtime, got: {preload}"
        )
    print(f"OK: LD_PRELOAD correctly unset for a static {sanitizer} runtime")
    return None


def _check_dynamic(sanitizer, preload):
    if f"libclang_rt.{sanitizer}.so" not in preload:
        return (
            f"expected LD_PRELOAD to contain libclang_rt.{sanitizer}.so, "
            f"got: {preload or '<unset>'}"
        )
    other = OTHER_SANITIZER[sanitizer]
    if f"libclang_rt.{other}.so" in preload:
        return (
            f"LD_PRELOAD unexpectedly also contains the {other} runtime: "
            f"{preload}"
        )
    print(f"OK: LD_PRELOAD={preload}")
    return None


# Dispatch on EXPECT_DYNAMIC instead of branching inline -- keeps the
# static/dynamic cases symmetric and easy to extend.
DYNAMIC_CHECKS = {
    "0": _check_static,
    "1": _check_dynamic,
}


def main():
    sanitizer = os.environ.get("EXPECT_SANITIZER", "")
    dynamic = os.environ.get("EXPECT_DYNAMIC", "")
    if not sanitizer or not dynamic:
        print("SKIP: EXPECT_SANITIZER/EXPECT_DYNAMIC not set, nothing to check")
        return 0

    check = DYNAMIC_CHECKS.get(dynamic)
    if check is None:
        print(f"FAIL: invalid EXPECT_DYNAMIC value: {dynamic}", file=sys.stderr)
        return 1

    error = check(sanitizer, os.environ.get("LD_PRELOAD", ""))
    if error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
