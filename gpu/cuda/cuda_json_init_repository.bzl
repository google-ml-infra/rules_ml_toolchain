# Copyright 2024 The TensorFlow Authors. All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Hermetic CUDA redistributions JSON repository initialization. Consult the WORKSPACE on how to use it."""

load(
    "//gpu:nvidia_common_rules.bzl",
    "json_init_repository",
)
load(
    "//gpu/cuda:cuda_redist_versions.bzl",
    "CUDA_REDIST_JSON_DICT",
    "CUDNN_REDIST_JSON_DICT",
    "MIRRORED_TARS_CUDA_REDIST_JSON_DICT",
    "MIRRORED_TARS_CUDNN_REDIST_JSON_DICT",
)

def _combined_redist_json_impl(repository_ctx):
    repository_ctx.file(
        "distributions.bzl",
        """load(
    "@standalone_cuda_redist_json//:distributions.bzl",
    _cuda_redistributions = "CUDA_REDISTRIBUTIONS",
)
load(
    "@cudnn_redist_json//:distributions.bzl",
    _cudnn_redistributions = "CUDNN_REDISTRIBUTIONS",
)

load(
    "@cuda_umd_redist_json//:distributions.bzl",
    _cuda_umd_redistributions = "CUDA_UMD_REDISTRIBUTIONS",
)

load(
    "@cuda_cublas_redist_json//:distributions.bzl",
    _cuda_cublas_redistributions = "CUDA_CUBLAS_REDISTRIBUTIONS",
)

_cuda_redistributions_updated = dict(
    _cuda_redistributions,
    cuda_cccl = _cuda_redistributions.get("cuda_cccl", _cuda_redistributions.get("cccl", {})),
    libcublas = _cuda_cublas_redistributions.get("libcublas", _cuda_redistributions.get("libcublas", {})),
    nvidia_driver = _cuda_umd_redistributions.get("nvidia_driver", {}),
)

CUDA_REDISTRIBUTIONS = _cuda_redistributions_updated

CUDNN_REDISTRIBUTIONS = _cudnn_redistributions
""",
    )
    repository_ctx.file(
        "BUILD",
        "",
    )

_combined_redist_json = repository_rule(
    implementation = _combined_redist_json_impl,
)

def cuda_json_init_repository(
        cuda_json_dict = CUDA_REDIST_JSON_DICT,
        cudnn_json_dict = CUDNN_REDIST_JSON_DICT,
        mirrored_tars_cuda_json_dict = MIRRORED_TARS_CUDA_REDIST_JSON_DICT,
        mirrored_tars_cudnn_json_dict = MIRRORED_TARS_CUDNN_REDIST_JSON_DICT):
    json_init_repository(
        name = "standalone_cuda_redist_json",
        toolkit_name = "CUDA",
        json_dict = cuda_json_dict,
        mirrored_tars_json_dict = mirrored_tars_cuda_json_dict,
        redist_version_env_vars = ["HERMETIC_CUDA_VERSION", "TF_CUDA_VERSION"],
        local_path_env_var = "LOCAL_CUDA_PATH",
        use_tar_file_env_var = "USE_CUDA_TAR_ARCHIVE_FILES",
    )

    json_init_repository(
        name = "cudnn_redist_json",
        toolkit_name = "CUDNN",
        json_dict = cudnn_json_dict,
        mirrored_tars_json_dict = mirrored_tars_cudnn_json_dict,
        redist_version_env_vars = ["HERMETIC_CUDNN_VERSION", "TF_CUDNN_VERSION"],
        local_path_env_var = "LOCAL_CUDNN_PATH",
        use_tar_file_env_var = "USE_CUDA_TAR_ARCHIVE_FILES",
    )

    json_init_repository(
        name = "cuda_umd_redist_json",
        toolkit_name = "CUDA_UMD",
        json_dict = cuda_json_dict,
        mirrored_tars_json_dict = mirrored_tars_cuda_json_dict,
        redist_version_env_vars = [
            "HERMETIC_CUDA_UMD_VERSION",
            "HERMETIC_CUDA_VERSION",
            "TF_CUDA_VERSION",
        ],
        local_path_env_var = "LOCAL_CUDA_PATH",
        use_tar_file_env_var = "USE_CUDA_TAR_ARCHIVE_FILES",
    )

    json_init_repository(
        name = "cuda_cublas_redist_json",
        toolkit_name = "CUDA_CUBLAS",
        json_dict = cuda_json_dict,
        mirrored_tars_json_dict = mirrored_tars_cuda_json_dict,
        redist_version_env_vars = [
            "HERMETIC_CUDA_CUBLAS_VERSION",
            "HERMETIC_CUDA_VERSION",
            "TF_CUDA_VERSION",
        ],
        local_path_env_var = "LOCAL_CUDA_PATH",
        use_tar_file_env_var = "USE_CUDA_TAR_ARCHIVE_FILES",
    )

    # This repository is needed to combine the CUDA and CUDNN redistributions.
    _combined_redist_json(
        name = "cuda_redist_json",
    )
