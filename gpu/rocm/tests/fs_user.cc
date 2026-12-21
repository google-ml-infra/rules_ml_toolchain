// Copyright 2026 Google LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     https://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
// ==============================================================================

// Shared library that uses std::filesystem, so that on GCC 8 sysroots the
// out-of-line definitions are pulled in from the static libstdc++fs.a.

#include <filesystem>
#include <string>

extern "C" __attribute__((visibility("default"))) int fs_user_component_count(
    const char* p) {
  int n = 0;
  for (const auto& part : std::filesystem::path(std::string(p))) {
    (void)part;
    ++n;
  }
  return n;
}
