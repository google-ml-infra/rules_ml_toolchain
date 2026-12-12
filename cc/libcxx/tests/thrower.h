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

#ifndef CC_LIBCXX_TESTS_THROWER_H_
#define CC_LIBCXX_TESTS_THROWER_H_

#include <string>

__attribute__((visibility("default"))) void throw_runtime_error(
    const char* message);

__attribute__((visibility("default"))) std::string make_heap_string(
    const char* prefix);

#endif  // CC_LIBCXX_TESTS_THROWER_H_
