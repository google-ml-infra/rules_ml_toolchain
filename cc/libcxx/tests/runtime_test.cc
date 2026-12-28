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

#include <atomic>
#include <cstdlib>
#include <new>
#include <stdexcept>
#include <string>

#include "cc/libcxx/tests/test_dso.h"

#if !__has_feature(address_sanitizer) && !__has_feature(thread_sanitizer)
#define TEST_CUSTOM_NEW_INTERPOSITION 1
#else
#define TEST_CUSTOM_NEW_INTERPOSITION 0
#endif

#if TEST_CUSTOM_NEW_INTERPOSITION
namespace {
std::atomic<int> g_new_calls = 0;
std::atomic<int> g_delete_calls = 0;
}  // namespace

void* operator new(std::size_t size) {
  ++g_new_calls;
  void* ptr = std::malloc(size == 0 ? 1 : size);
  if (!ptr) {
    throw std::bad_alloc();
  }
  return ptr;
}

void operator delete(void* ptr) noexcept {
  if (ptr) {
    ++g_delete_calls;
    std::free(ptr);
  }
}

void operator delete(void* ptr, std::size_t) noexcept {
  operator delete(ptr);
}
#endif  // TEST_CUSTOM_NEW_INTERPOSITION

int main() {
  // 1. Cross-DSO C++ exception handling over shared libc++_hermetic.so.X.
  bool caught = false;
  try {
    throw_runtime_error("cross-dso-error");
  } catch (const std::runtime_error& e) {
    caught = (std::string(e.what()) == "cross-dso-error");
  }
  if (!caught) {
    // Failed to catch std::runtime_error thrown across DSO boundary.
    return 1;
  }

  // 2. Global operator new/delete interposition strictly inside test_dso
  // and libc++_hermetic.so.X (no allocation/free in runtime_test itself).
#if TEST_CUSTOM_NEW_INTERPOSITION
  const int before_new = g_new_calls;
  const int before_delete = g_delete_calls;
  const std::size_t len = exercise_heap_alloc("interpose");
  if (len < 256) {
    // Unexpectedly short result from exercise_heap_alloc (expected >= 256-byte payload).
    return 2;
  }
  if (g_new_calls <= before_new) {
    // Custom operator new was not called by test_dso / libc++_hermetic.so.X.
    return 3;
  }
  if (g_delete_calls <= before_delete) {
    // Custom operator delete was not called by test_dso / libc++_hermetic.so.X.
    return 4;
  }
#endif

  return 0;
}
