/* Copyright 2025 Google LLC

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

#include <iostream>
#include <cassert>
#include <string>
#include <vector>

#include "gtest/gtest.h"

void trigger_use_after_free() {
    int* ptr = new int(12);
    delete ptr;
    std::cout << *ptr << std::endl; // Error: Use after free
}

TEST(SanitizersTest, SanitizersTest) {
    EXPECT_DEATH({
        trigger_use_after_free();
    }, "AddressSanitizer: heap-use-after-free");
}

TEST(SanitizersTest, SkipsSanitizationWhenIgnorelisted) {
  // Verify execution succeeds cleanly without an ASan abort when
  // compiled with the ignorelist flag covering trigger_use_after_free().
  trigger_use_after_free();
}
