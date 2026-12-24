# Copyright 2025 Google LLC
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

REDIST_DICT = {
    "oneapi": {
        "ubuntu_24.10_2025.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2025.1.3.7.tar.gz",
            "2213104bd122336551aa144512e7ab99e4a84220e77980b5f346edc14ebd458a",
            "oneapi",
        ],
        "ubuntu_24.04_2025.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2025.1.3.7.tar.gz",
            "2213104bd122336551aa144512e7ab99e4a84220e77980b5f346edc14ebd458a",
            "oneapi",
        ],
        "ubuntu_22.04_2025.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2025.1.3.7.tar.gz",
            "2213104bd122336551aa144512e7ab99e4a84220e77980b5f346edc14ebd458a",
            "oneapi",
        ],
        "ubuntu_24.10_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2026.0.0.tar.gz",
            "1d8633ef69020ecb8f495979c56c6a9db0a3d1343a0697863dcf7fba097a369b",
            "oneapi",
        ],
        "ubuntu_24.04_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2026.0.0.tar.gz",
            "1d8633ef69020ecb8f495979c56c6a9db0a3d1343a0697863dcf7fba097a369b",
            "oneapi",
        ],
        "ubuntu_24.04_2026.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-oneapi-base-toolkit-2026.1.0.tar.gz",
            "0e37f30390d9ae168b0777fa469122af1ebafd04b82cd7301983eeaad7f5848b",
            "oneapi",
        ],
        "ubuntu_24.04_2026.2": [
            "https://d3q76yfpnzmnjx.cloudfront.net/intel-deep-learning-essentials-2026.2.0.tar.gz",
            "85bdcb05af94cecd41947e65a2dc34ad6e3ba24b298cb0ec0f6c5d6209443367",
            "oneapi",
        ],
    },
    "level_zero": {
        "ubuntu_24.10_2025.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/level-zero-1.36.0.tar.gz",
            "4f53722ff0d674613bba10f72ac16cce647582e09eede9d3b16bfb49acec9d94",
            "level-zero-1.36.0",
        ],
        "ubuntu_24.10_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/level-zero-1.36.0.tar.gz",
            "4f53722ff0d674613bba10f72ac16cce647582e09eede9d3b16bfb49acec9d94",
            "level-zero-1.36.0",
        ],
        "ubuntu_24.04_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/level-zero-1.36.0.tar.gz",
            "4f53722ff0d674613bba10f72ac16cce647582e09eede9d3b16bfb49acec9d94",
            "level-zero-1.36.0",
        ],
        "ubuntu_24.04_2026.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/level-zero-1.36.0.tar.gz",
            "4f53722ff0d674613bba10f72ac16cce647582e09eede9d3b16bfb49acec9d94",
            "level-zero-1.36.0",
        ],
        "ubuntu_24.04_2026.2": [
            "https://d3q76yfpnzmnjx.cloudfront.net/level-zero-1.36.0.tar.gz",
            "4f53722ff0d674613bba10f72ac16cce647582e09eede9d3b16bfb49acec9d94",
            "level-zero-1.36.0",
        ],
    },
    "zero_loader": {
        # Level Zero loader 1.36 (libze1_1.36.0+u22.04 from the oneapi-src/level-zero v1.36.0
        # release), to match the compute runtime of OMIX 0.6.0 (26.48). The u22.04 build needs
        # only glibc 2.34, so it also runs on Ubuntu 22.04; the u24.04 build needs glibc 2.38.
        "ubuntu_24.10_2025.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/ze_loader_libs_1.36_u22.04.tar.gz",
            "0db6309dec536996fba69e868c2155426179aedabcaccaeab10c1bd89e4c91bf",
            "",
        ],
        "ubuntu_24.10_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/ze_loader_libs_1.36_u22.04.tar.gz",
            "0db6309dec536996fba69e868c2155426179aedabcaccaeab10c1bd89e4c91bf",
            "",
        ],
        "ubuntu_24.04_2026.0": [
            "https://d3q76yfpnzmnjx.cloudfront.net/ze_loader_libs_1.36_u22.04.tar.gz",
            "0db6309dec536996fba69e868c2155426179aedabcaccaeab10c1bd89e4c91bf",
            "",
        ],
        "ubuntu_24.04_2026.1": [
            "https://d3q76yfpnzmnjx.cloudfront.net/ze_loader_libs_1.36_u22.04.tar.gz",
            "0db6309dec536996fba69e868c2155426179aedabcaccaeab10c1bd89e4c91bf",
            "",
        ],
        "ubuntu_24.04_2026.2": [
            "https://d3q76yfpnzmnjx.cloudfront.net/ze_loader_libs_1.36_u22.04.tar.gz",
            "0db6309dec536996fba69e868c2155426179aedabcaccaeab10c1bd89e4c91bf",
            "",
        ],
    },
}

BUILD_TEMPLATES = {
    "oneapi": {
        "repo_name": "oneapi",
        "version_to_template": {
            "ubuntu_24.10_2025.1": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_24.04_2025.1": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_22.04_2025.1": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_24.10_2026.0": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_24.04_2026.0": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_24.04_2026.1": "//gpu/sycl:oneapi.BUILD.tpl",
            "ubuntu_24.04_2026.2": "//gpu/sycl:oneapi.BUILD.tpl",
        },
    },
    "level_zero": {
        "repo_name": "level_zero",
        "version_to_template": {
            "ubuntu_24.10_2025.1": "//gpu/sycl:level_zero.BUILD",
            "ubuntu_24.10_2026.0": "//gpu/sycl:level_zero.BUILD",
            "ubuntu_24.04_2026.0": "//gpu/sycl:level_zero.BUILD",
            "ubuntu_24.04_2026.1": "//gpu/sycl:level_zero.BUILD",
            "ubuntu_24.04_2026.2": "//gpu/sycl:level_zero.BUILD",
        },
    },
    "zero_loader": {
        "repo_name": "zero_loader",
        "version_to_template": {
            "ubuntu_24.10_2025.1": "//gpu/sycl:zero_loader.BUILD",
            "ubuntu_24.10_2026.0": "//gpu/sycl:zero_loader.BUILD",
            "ubuntu_24.04_2026.0": "//gpu/sycl:zero_loader.BUILD",
            "ubuntu_24.04_2026.1": "//gpu/sycl:zero_loader.BUILD",
            "ubuntu_24.04_2026.2": "//gpu/sycl:zero_loader.BUILD",
        },
    },
}
