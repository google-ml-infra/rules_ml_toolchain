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

#include "cc/libcxx/tests/test_dso.h"

#include <sstream>
#include <stdexcept>
#include <string>

void throw_runtime_error(const char* message) {
  throw std::runtime_error(message);
}

std::size_t exercise_heap_alloc(const char* prefix) {
  // Call global `new`/`delete` directly so this shared library carries
  // undefined `operator new`/`delete` symbols (verified as privately versioned
  // by symbol_version_test.py), and also trigger heap allocations inside libc++
  // (256 bytes exceeds small-string optimization).
  char* separator = new char(':');
  const std::string payload(256, 'x');

  std::ostringstream stream;
  stream << prefix;
  stream << *separator;
  stream << payload;
  const std::size_t len = stream.str().size();

  delete separator;
  return len;
}

extern "C" int throw_and_catch_runtime_error() {
  try {
    throw_runtime_error("dlopen-coexistence-error");
  } catch (const std::runtime_error& e) {
    return std::string(e.what()) == "dlopen-coexistence-error" ? 0 : 1;
  }
  return 2;
}
