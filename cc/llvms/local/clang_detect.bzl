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

"""Shared system-clang detection helpers.

Used by both local_clang_configure (metadata-only) and local_llvm_configure
(hermetic-LLVM-compatible repo backed by the system clang).
"""

load(
    "//common:common.bzl",
    "execute",
    "get_host_environ",
    "which",
)

CLANG_COMPILER_PATH = "CLANG_COMPILER_PATH"

def find_clang(repository_ctx):
    """Find the clang compiler path."""
    clang_path = get_host_environ(repository_ctx, CLANG_COMPILER_PATH)
    if clang_path:
        if clang_path.startswith("/"):
            return clang_path

        # Try to find it in PATH
        found = which(repository_ctx, clang_path)
        if found:
            return found

    return None

def get_clang_resource_dir(repository_ctx, clang_path):
    """Get clang resource directory using -print-resource-dir."""
    result = execute(repository_ctx, [clang_path, "-print-resource-dir"])
    if result.return_code == 0:
        return result.stdout.strip()
    return ""

def get_clang_version(repository_ctx, clang_path):
    """Get clang version."""
    result = execute(repository_ctx, [clang_path, "--version"])
    if result.return_code == 0:
        # Parse "clang version X.Y.Z" or "Ubuntu clang version X.Y.Z"
        for line in result.stdout.split("\n"):
            if "clang version" in line.lower():
                parts = line.split(" ")
                for i, part in enumerate(parts):
                    if part == "version" and i + 1 < len(parts):
                        return parts[i + 1]
    return ""
