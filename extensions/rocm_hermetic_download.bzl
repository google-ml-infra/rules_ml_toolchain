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

"""Module extension for ROCm hermetic download (for testing purposes only)."""

load(
    "//gpu/rocm:hipcc_configure.bzl",
    "hipcc_configure",
)
load(
    "//gpu/rocm:rocm_hermetic_download.bzl",
    "rocm_hermetic_download",
)

def _rocm_hermetic_download_ext_impl(mctx):
    """Implementation of the rocm_hermetic_download_ext module extension."""

    # Get the local ROCm, or the distribution URL and hash, from environment variables
    rocm_path = mctx.os.environ.get("ROCM_PATH", "")
    rocm_url = mctx.os.environ.get("ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_URL", "")
    rocm_sha256 = mctx.os.environ.get("ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_HASH", "")
    tf_need_rocm = mctx.os.environ.get("TF_NEED_ROCM", "0")

    # Without ROCM_PATH, ROCm needs a URL and hash
    if tf_need_rocm == "1" and not rocm_path:
        if not rocm_url:
            fail(
                "ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_URL environment variable is not set. " +
                "Please set it to the URL of the ROCm distribution tarball or override the extension to provide your custom downloader.",
            )

        if not rocm_sha256:
            fail(
                "ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_HASH environment variable is not set. " +
                "Please set it to the SHA256 hash of the ROCm distribution tarball or override the extension to provide your custom downloader.",
            )

    # Download the ROCm distribution for testing (URL and SHA256 from environment variables)
    # If URL/hash are empty, this creates a dummy BUILD file
    rocm_hermetic_download(
        name = "rocm_hermetic_dist",
        rocm_path = rocm_path,
        url = rocm_url,
        sha256 = rocm_sha256,
    )

    # Create config_rocm_hipcc for testing using the hermetic distribution
    # Note: Production consumers should create their own config_rocm_hipcc
    # pointing to their local ROCm installation
    # hipcc_configure will check TF_NEED_ROCM and create dummy repo if not set
    hipcc_configure(
        name = "config_rocm_hipcc",
        rocm_dist = "@rocm_hermetic_dist//:rocm_root",
    )

rocm_hermetic_download_ext = module_extension(
    implementation = _rocm_hermetic_download_ext_impl,
    environ = [
        "TF_NEED_ROCM",
        "ROCM_PATH",
        "ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_URL",
        "ML_TOOLCHAIN_HIPCC_ROCM_DISTRO_HASH",
    ],
    doc = """ROCm hermetic download module extension for testing.

This extension downloads a hardcoded ROCm distribution and creates config_rocm_hipcc
for testing purposes only. For production use, consumers should provide their own
ROCm installation and config_rocm_hipcc.

Usage in MODULE.bazel:

```starlark
rocm_hermetic = use_extension("@rules_ml_toolchain//extensions:rocm_hermetic_download.bzl", "rocm_hermetic_download_ext")
use_repo(rocm_hermetic, "rocm_hermetic_dist", "config_rocm_hipcc")
```
""",
)
