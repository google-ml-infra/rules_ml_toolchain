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

#ifndef CC_LIBCXX_TESTS_TEST_DSO_H_
#define CC_LIBCXX_TESTS_TEST_DSO_H_

#include <cstddef>

void throw_runtime_error(const char* message);

// Allocates and deallocates completely inside test_dso (via both direct
// global new/delete and libc++ internals) so callers can verify allocator
// interposition without allocating or freeing in the caller itself.
std::size_t exercise_heap_alloc(const char* prefix);

// C-callable entry point for dlopen/ctypes coexistence tests (throws and
// catches std::runtime_error inside test_dso; returns 0 on success).
extern "C" int throw_and_catch_runtime_error();

#endif  // CC_LIBCXX_TESTS_TEST_DSO_H_
