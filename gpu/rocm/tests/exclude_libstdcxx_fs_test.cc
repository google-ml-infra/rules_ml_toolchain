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

// Checks the exclude_libstdcxx_fs toolchain feature: symbols that come from
// the static libstdc++fs.a must not be exported from a shared object, so that
// other DSOs (e.g. hipblaslt, rocblas) keep binding to the system libstdc++.

#include <dlfcn.h>

#include <cstdlib>
#include <string>

#include "gtest/gtest.h"

namespace {

void* OpenFsUser() {
  const char* dir = std::getenv("TEST_SRCDIR");
  const char* ws = std::getenv("TEST_WORKSPACE");
  std::string path = std::string(dir ? dir : ".") + "/" + (ws ? ws : "_main") +
                     "/gpu/rocm/tests/libfs_user.so";
  void* handle = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
  EXPECT_NE(handle, nullptr) << dlerror();
  return handle;
}

TEST(ExcludeLibstdcxxFsTest, LibraryWorks) {
  void* handle = OpenFsUser();
  ASSERT_NE(handle, nullptr);
  auto count = reinterpret_cast<int (*)(const char*)>(
      dlsym(handle, "fs_user_component_count"));
  ASSERT_NE(count, nullptr) << dlerror();
  EXPECT_EQ(count("a/b/c"), 3);
  dlclose(handle);
}

TEST(ExcludeLibstdcxxFsTest, LibstdcxxFsSymbolsAreNotExported) {
  void* handle = OpenFsUser();
  ASSERT_NE(handle, nullptr);
  // std::filesystem::path::_M_split_cmpts(), defined in GCC 8's libstdc++fs.a
  // (and in libstdc++.so.6 of GCC >= 9, which the library does not depend on
  // when built against a GCC 8 sysroot).
  for (const char* sym : {"_ZNSt10filesystem7__cxx114path14_M_split_cmptsEv",
                          "_ZNSt10filesystem4path14_M_split_cmptsEv"}) {
    Dl_info info;
    void* addr = dlsym(handle, sym);
    if (addr != nullptr && dladdr(addr, &info) && info.dli_fname) {
      EXPECT_EQ(std::string(info.dli_fname).find("libfs_user.so"),
                std::string::npos)
          << sym << " is exported from " << info.dli_fname;
    }
  }
  dlclose(handle);
}

}  // namespace
