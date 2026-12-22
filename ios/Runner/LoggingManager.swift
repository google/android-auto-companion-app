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

public import AndroidAutoConnectedDeviceManager
internal import AndroidAutoLogger
public import Foundation
internal import third_party_companion_protos_companion_protos

typealias LoggingMessage = Com_Google_Companionprotos_LoggingMessage

/// A delegate to be notified of log sharing event.
@MainActor public protocol LoggingManagerDelegate: AnyObject {
  /// Called when an new log file has been stored for a connected car.
  ///
  /// - Parameters:
  ///   - loggingManager: The manager handling log sharing.
  ///   - car: The car that the logs come from.
  func loggingManager(_ loggingManager: LoggingManager, didStoreLogsFor car: Car)
}

/// A feature that enables log sharing between phone and IHU.
public final class LoggingManager: FeatureManager {
  private static let log = Logger(
    subsystem: "com.google.ios.aae.trustagentclient",
    category: "LoggingManager"
  )

  static let recipientUUID = UUID(uuidString: "675836fb-18ed-4c60-94cd-131352e8a5b7")!
  private static let version: Int32 = 1

  var util: FileUtil

  /// Factory for making the persistent store.
  private let persistentStoreFactory: PersistentLogStoreFactory

  public override var featureID: UUID {
    return Self.recipientUUID
  }

  /// Delegate to be notified of logging event.
  public weak var delegate: LoggingManagerDelegate?

  /// Initialize with `FileLogStoreFactory`.
  public override convenience init(connectedCarManager: ConnectedCarManager) {
    self.init(
      connectedCarManager: connectedCarManager, persistentStoreFactory: FileLogStoreFactory())
  }

  /// Initialize using the specified persistence.
  ///
  /// - Parameters:
  ///   - connectedCarManager: The manager of connecting cars.
  ///   - persistentStoreFactory: Factory to use for persistence.
  init(connectedCarManager: ConnectedCarManager, persistentStoreFactory: PersistentLogStoreFactory)
  {
    self.persistentStoreFactory = persistentStoreFactory
    self.util = LoggingFileUtil(persistentStoreFactory)
    super.init(connectedCarManager: connectedCarManager)
  }

  public override func onMessageReceived(_ message: Data, from car: Car) {
    guard let loggingMessage = try? LoggingMessage(serializedBytes: message) else {
      Self.log.error("Failed to decode message from serialized data.")
      return
    }
    handleLoggingMessage(loggingMessage, from: car)
  }

  /// Fetch log file from connected cars
  public func fetchLogFileFromConnectedCars() {
    sendLogRequestMessageToConnectedCars()
  }

  private func handleLoggingMessage(_ message: LoggingMessage, from car: Car) {
    Self.log.debug("Received logging message type \(message.type.rawValue).")
    switch message.type {
    case .startSending:
      handleStartSendingMessage(from: car)
    case .log:
      handleLogMessage(message.payload, from: car)
    case .error:
      handleErrorMessage(from: car)
    case .ack:
      Self.log.debug("Received ack message from car: (\(car.logName)), ignoring.")
    case .unknown, .UNRECOGNIZED(_):
      fallthrough
    @unknown default:
      Self.log.error("Unhandled message type \(message.type.rawValue).")
    }
  }

  private func handleStartSendingMessage(from car: Car) {
    do {
      guard let messageData = try getLastlogFile() else {
        Self.log.debug(
          "No log file found while attempting to send messages to the car: (\(car.logName)).")
        return
      }
      try sendMessage(messageData, to: car)
    } catch {
      Self.log.error("Error when sending log to car: (\(car.logName)).")
    }
  }

  private func handleLogMessage(_ data: Data, from car: Car) {
    Self.log.debug("Received log message from car: (\(car.logName)).")
    do {
      try util.writeLogFile(data: data, carName: car.logName)
    } catch {
      Self.log.error("Failed to write log file from car: (\(car.logName)) to storage.")
    }
    delegate?.loggingManager(self, didStoreLogsFor: car)
  }

  private func handleErrorMessage(from car: Car) {
    Self.log.error("Received error logging message from car: (\(car.logName)).")
  }

  private func getLastlogFile() throws -> Data? {
    if let url = util.getLogFileURLs().last {
      let logData = try util.readLogFile(contentsOf: url)
      return try makeMessageData(type: .log, payload: logData)
    }
    Self.log.debug("No log file to send, ignoring.")
    return nil
  }

  private func sendLogRequestMessageToConnectedCars() {
    securedCars.forEach { car in
      sendLogRequestMessage(to: car)
    }
  }

  private func sendLogRequestMessage(to car: Car) {
    Self.log("Sending log request message to car: \(car.logName).")
    do {
      let messageData = try makeMessageData(type: .startSending)
      try sendMessage(messageData, to: car)
    } catch {
      Self.log.error("Error when sending log request message to car: \(car.logName)")
    }
  }

  private func makeMessageData(type: LoggingMessage.MessageType, payload: Data? = nil) throws
    -> Data
  {
    let message = makeMessage(type: type, payload: payload)
    return try message.serializedData()
  }

  private func makeMessage(type: LoggingMessage.MessageType, payload: Data? = nil) -> LoggingMessage
  {
    var message = LoggingMessage()
    message.version = Self.version
    message.type = type
    if let payload = payload {
      message.payload = payload
    }
    return message
  }
}
