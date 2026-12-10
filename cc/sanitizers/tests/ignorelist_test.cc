/* Copyright 2026 Google LLC

Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
============================================================================== */

#include "gtest/gtest.h"

int trigger_use_after_free() {
    int* ptr = new int(12);
    delete ptr;
    return *ptr; // Error: Use after free
}

// Unlike asan_test.cc, this test does NOT expect a crash: this source file
// is listed in ignorelist.txt, so when built with
// --config=asan
// --@rules_ml_toolchain//common:sanitizers_compile_ignorelist=//cc/sanitizers/tests:ignorelist.txt
// ASan must not instrument it, and the use-after-free above must not abort
// the process. Without that ignorelist override, ASan does instrument this
// file and this test fails instead -- that's what proves the ignorelist
// flag actually reaches clang and takes effect.
TEST(SanitizersIgnorelistTest, IgnoredFileDoesNotTriggerAsan) {
    trigger_use_after_free();
}
