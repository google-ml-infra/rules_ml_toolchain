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

#include <dlfcn.h>

#include <atomic>
#include <cstdlib>
#include <new>
#include <stdexcept>
#include <string>

#include "cc/libcxx/tests/thrower.h"

#if !__has_feature(address_sanitizer) && !__has_feature(thread_sanitizer)
#define TEST_CUSTOM_NEW_INTERPOSITION 1
#else
#define TEST_CUSTOM_NEW_INTERPOSITION 0
#endif

#if TEST_CUSTOM_NEW_INTERPOSITION
namespace {
std::atomic<int> g_new_calls{0};
std::atomic<int> g_delete_calls{0};
}  // namespace

void* operator new(std::size_t size) {
  g_new_calls.fetch_add(1, std::memory_order_relaxed);
  void* ptr = std::malloc(size == 0 ? 1 : size);
  if (!ptr) {
    throw std::bad_alloc();
  }
  return ptr;
}

void operator delete(void* ptr) noexcept {
  if (ptr) {
    g_delete_calls.fetch_add(1, std::memory_order_relaxed);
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
    return 1;
  }

  // 2. Coexistence with system libstdc++.so.6 loaded RTLD_GLOBAL (if available).
  void* stdcxx_handle = dlopen("libstdc++.so.6", RTLD_NOW | RTLD_GLOBAL);
  caught = false;
  try {
    throw_runtime_error("after-libstdcxx-dlopen");
  } catch (const std::runtime_error& e) {
    caught = (std::string(e.what()) == "after-libstdcxx-dlopen");
  }
  if (stdcxx_handle) {
    dlclose(stdcxx_handle);
  }
  if (!caught) {
    return 2;
  }

  // 3. Global operator new/delete interposition from shared library and libc++.
#if TEST_CUSTOM_NEW_INTERPOSITION
  const int before_new = g_new_calls.load(std::memory_order_relaxed);
  const int before_delete = g_delete_calls.load(std::memory_order_relaxed);
  {
    std::string s = make_heap_string("interpose");
    if (s.size() < 256) {
      return 3;
    }
  }
  if (g_new_calls.load(std::memory_order_relaxed) <= before_new) {
    return 4;
  }
  if (g_delete_calls.load(std::memory_order_relaxed) <= before_delete) {
    return 5;
  }
#endif

  return 0;
}
