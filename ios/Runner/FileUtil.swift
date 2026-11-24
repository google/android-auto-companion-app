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

/// Protocol for log file util.
protocol FileUtil {
  /// Write log file to persistence storage.
  ///
  /// - Parameters:
  ///   - name: Name of the car that the logs come from.
  func writeLogFile(data: Data, carName: String) throws

  /// Read log file from storage with the given url.
  func readLogFile(contentsOf url: URL) throws -> Data?

  /// Get the existing URLs for the log files.
  func getLogFileURLs() -> [URL]
}

/// Util class for log files.
struct LoggingFileUtil: FileUtil {
  /// Factory for making the persistent store.
  private let persistentStoreFactory: PersistentLogStoreFactory

  /// Initialize with `FileUtil` for persistence.
  ///
  /// - Parameter persistentStoreFactory: Factory to use for persistence.
  init(_ persistentStoreFactory: PersistentLogStoreFactory) {
    self.persistentStoreFactory = persistentStoreFactory
  }

  /// Write log file to persistence storage.
  ///
  /// - Parameters:
  ///   - name: Name of the car that the logs come from.
  func writeLogFile(data: Data, carName: String) throws {
    let store = try persistentStoreFactory.makeStore(
      directory: LogArchiver.logDirectory, date: Date(), carName: carName)
    store.appendData(data)
  }

  /// Read log file from storage with the given url.
  func readLogFile(contentsOf url: URL) throws -> Data? {
    return try Data(contentsOf: url)
  }

  /// Get the existing URLs for the log files.
  func getLogFileURLs() -> [URL] {
    return LoggingHandlers.archiver.getLogURLs()
  }
}
