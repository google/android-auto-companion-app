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

private import AndroidAutoConnectedDeviceManager
internal import AndroidAutoConnectedDeviceManagerMocks
internal import XCTest
internal import third_party_companion_protos_companion_protos

@testable 
typealias LoggingMessage = Com_Google_Companionprotos_LoggingMessage

/// Unit tests for `LoggingManager`.
class LoggingManagerTest: XCTestCase {
  private let testCarId = "testCarId"
  private let testCarName = "testCarName"
  private var connectedCarManagerMock: ConnectedCarManagerMock!
  private var utilMock: FileUtilMock!
  private var loggingManager: LoggingManager!

  override func setUp() async throws {
    try await super.setUp()
    continueAfterFailure = false

    await setUpOnMain()
  }

  @MainActor private func setUpOnMain() {
    connectedCarManagerMock = ConnectedCarManagerMock()
    utilMock = FileUtilMock()

    loggingManager = LoggingManager(
      connectedCarManager: connectedCarManagerMock, persistentStoreFactory: FakeLogStoreFactory())
    loggingManager.util = utilMock
  }

  @MainActor func testFetchLogFileFromConnectedCars() {
    let car = Car(id: testCarId, name: testCarName)
    let channel = SecuredCarChannelMock(car: car)
    let logRequestMessage = makeMessageData(type: .startSending)

    // Car needs to be connected.
    connectedCarManagerMock.triggerSecureChannelSetUp(with: channel)
    loggingManager.fetchLogFileFromConnectedCars()
    XCTAssertEqual(channel.writtenMessages.count, 1)
    XCTAssertEqual(channel.writtenMessages[0], logRequestMessage)
  }

  @MainActor func testMessageReceived_sendRequest() {
    let car = Car(id: testCarId, name: testCarName)
    let channel = SecuredCarChannelMock(car: car)
    let logRequestMessage = makeMessageData(type: .startSending)
    let url = URL(fileURLWithPath: "file:///Tests/Test.aalog")
    let log = Data("log".utf8)
    let logMessage = makeMessageData(type: .log, payload: log)
    utilMock.addLogFile(url: url, logFile: log)

    // Car needs to be connected.
    connectedCarManagerMock.triggerSecureChannelSetUp(with: channel)

    channel.triggerMessageReceived(logRequestMessage, from: LoggingManager.recipientUUID)

    XCTAssertEqual(channel.writtenMessages.count, 1)
    XCTAssertEqual(channel.writtenMessages[0], logMessage)
  }

  @MainActor func testMessageReceived_writesCarLogs() {
    let car = Car(id: testCarId, name: testCarName)
    let channel = SecuredCarChannelMock(car: car)
    let log = Data("log".utf8)
    let logMessage = makeMessageData(type: .log, payload: log)

    // Car needs to be connected.
    connectedCarManagerMock.triggerSecureChannelSetUp(with: channel)

    channel.triggerMessageReceived(logMessage, from: LoggingManager.recipientUUID)

    let writtenData = utilMock.writtenLogFiles[testCarName]
    XCTAssertNotNil(writtenData)

    XCTAssertEqual(writtenData!.count, 1)
    XCTAssertEqual(writtenData![0], log)
  }

  private func makeMessageData(
    type: LoggingMessage.MessageType,
    payload: Data? = nil
  ) -> Data {
    var message = LoggingMessage()
    message.version = 1
    message.type = type
    if let payload = payload {
      message.payload = payload
    }

    return try! message.serializedData()
  }
}

/// Mock `FileUtil`.
class FileUtilMock: FileUtil {
  private var logFiles: [URL: Data] = [:]

  /// A map of car names to log files that were written for that car.
  var writtenLogFiles: [String: [Data]] = [:]

  /// Initialize with `FileUtil` for persistence.
  init() {}

  func writeLogFile(data: Data, carName: String) throws {
    if writtenLogFiles[carName] == nil {
      writtenLogFiles[carName] = []
    }
    writtenLogFiles[carName]?.append(data)
  }

  func readLogFile(contentsOf url: URL) throws -> Data? {
    return logFiles[url]
  }

  func getLogFileURLs() -> [URL] {
    return logFiles.map({ $0.key })
  }

  func addLogFile(url: URL, logFile: Data) {
    logFiles[url] = logFile
  }
}
