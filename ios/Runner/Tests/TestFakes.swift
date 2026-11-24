// Copyright 2026 Google LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//      http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

internal import AndroidAutoLogger
internal import Foundation

/// A fake `PerisistentLogStoreFactory` that returns `FakePersistenLogStore`s.
struct FakeLogStoreFactory: PersistentLogStoreFactory {
  func makeStore(directory: String, date: Date, carName: String?) -> PersistentLogStore {
    return FakePersistentLogStore()
  }
}

/// A fake implementation of `PerisistentLogStore` that does not do anything.
struct FakePersistentLogStore: PersistentLogStore {
  func canLogDate(_ date: Date) -> Bool {
    return true
  }

  func writeRecord(_ record: LogRecord) throws {}

  func appendData(_ data: Data) {}
}
