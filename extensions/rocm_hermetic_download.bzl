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

load(
    "//gpu/rocm:hipcc_configure.bzl",
    "hipcc_configure",
)
load(
    "//gpu/rocm:rocm_hermetic_download.bzl",
    "rocm_hermetic_download",
)

def _rocm_hermetic_download_ext_impl(_mctx):
    """Implementation of the rocm_hermetic_download_ext module extension."""

    rocm_hermetic_download(name = "rocm_hermetic_dist")

    hipcc_configure(
        name = "config_rocm_hipcc",
        rocm_dist = "@rocm_hermetic_dist//:rocm_root",
    )

rocm_hermetic_download_ext = module_extension(
    implementation = _rocm_hermetic_download_ext_impl,
    doc = """ROCm hermetic download module extension.

This extension provides the ROCm distribution selected by the ROCM_DISTRO_URL and
ROCM_DISTRO_HASH (or ROCM_PATH) environment variables and creates config_rocm_hipcc.

Usage in MODULE.bazel:

```starlark
rocm_hermetic = use_extension("@rules_ml_toolchain//extensions:rocm_hermetic_download.bzl", "rocm_hermetic_download_ext")
use_repo(rocm_hermetic, "rocm_hermetic_dist", "config_rocm_hipcc")
```
""",
)
