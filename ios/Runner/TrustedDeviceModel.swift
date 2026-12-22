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
public import AndroidAutoLogger
public import CoreBluetooth

/// Common model for the trusted device state. Subclass this for each platform.
@MainActor
open class TrustedDeviceModel:
  NSObject,
  ConnectionManagerAssociationDelegate,
  LoggingManagerDelegate,
  TrustAgentManagerDelegate
{
  public typealias ConnectionManager = CoreBluetoothConnectionManager

  public let connectionManager: ConnectionManager
  public let trustAgentManager: TrustAgentManager
  public let loggingManager: LoggingManager
  public let periodicPingManager: PeriodicPingManager

  public var discoveredCars: [String: CBPeripheral] = [:]

  private var stateObservationHandle: ObservationHandle?
  private var connectObservationHandle: ObservationHandle?
  private var connectErrorObservationHandle: ObservationHandle?
  private var disconnectObservationHandle: ObservationHandle?
  private var secureChannelObservationHandle: ObservationHandle?

  public let log: Logger

  public static func makeConnectionManager() -> ConnectionManager {
    return CoreBluetoothConnectionManager()
  }

  public convenience init(_ dummy: Void = ()) {
    self.init(connectionManager: Self.makeConnectionManager())
  }

  public init(connectionManager: ConnectionManager) {
    log = Logger(for: type(of: self))

    self.connectionManager = connectionManager
    trustAgentManager = TrustAgentManager(connectedCarManager: connectionManager)
    loggingManager = LoggingManager(connectedCarManager: connectionManager)
    periodicPingManager = PeriodicPingManager(connectedCarManager: connectionManager)

    super.init()

    connectionManager.associationDelegate = self
    loggingManager.delegate = self
    trustAgentManager.delegate = self

    stateObservationHandle = connectionManager.observeStateChange { [weak self] _, state in
      // No need to convey any other states back to the flutter app.
      if state.isOther { return }

      self?.onStateChange(state: state)
    }

    connectObservationHandle = connectionManager.observeConnection { [weak self] _, car in
      self?.onConnection(car: car)
    }

    connectErrorObservationHandle = connectionManager.observeConnectionError {
      [weak self] _, car, error in self?.onConnectionError(car: car, error: error)
    }

    disconnectObservationHandle = connectionManager.observeDisconnection { [weak self] _, car in
      self?.onDisconnection(car: car)
    }

    secureChannelObservationHandle = connectionManager.observeSecureChannelSetUp {
      [weak self] _, securedCarChannel in
      self?.onSecureChannelSetup(car: securedCarChannel.car)
    }
  }

  deinit {
    let stateObservationHandle = self.stateObservationHandle
    let connectObservationHandle = self.connectObservationHandle
    let connectErrorObservationHandle = self.connectErrorObservationHandle
    let disconnectObservationHandle = self.disconnectObservationHandle
    let secureChannelObservationHandle = self.secureChannelObservationHandle

    Task { @MainActor in
      stateObservationHandle?.cancel()
      connectObservationHandle?.cancel()
      connectErrorObservationHandle?.cancel()
      disconnectObservationHandle?.cancel()
      secureChannelObservationHandle?.cancel()
    }
  }

  /// Determine whether there is a secure connection with the car having the specified id.
  ///
  /// - Parameter car: The car for which to check for the secure connection.
  /// - Returns: `true` if the car is connected securely.
  public func isCarConnectedSecurely(_ car: Car) -> Bool {
    return connectionManager.isCarConnectedSecurely(car)
  }

  /// Begins the association process with the given car.
  ///
  /// - Parameter car: the car to associate.
  public func associate(_ car: Car) {
    guard connectionManager.state.isPoweredOn else {
      log.error("Associate car method invoked when BLE adapter is not on. Ignoring.")
      return
    }

    guard let carToAssociate = discoveredCars[car.id] else {
      log.error(
        "Call to associate a car with UUID \(car.id), but no cars with that UUID found. Ignoring.")
      return
    }

    log.debug("Call to associate car with UUID \(car.id)")

    do {
      try connectionManager.associate(carToAssociate)
    } catch {
      log.error("Association was unsuccessful: \(error.localizedDescription)")
    }
  }

  public func associateCar(using url: URL, namePrefix: String) {
    log("Request to associate car from URL: \(url)")

    connectionManager.requestRadioStateAction { [weak self] state in
      guard let self = self else { return }

      guard state.isPoweredOn else {
        self.log.error("Request to associate car, but radio is not powered on.")
        return
      }

      do {
        let outOfBandDataSource = try OutOfBandAssociationDataSource(url)
        self.connectionManager.scanForCarsToAssociate(
          namePrefix: namePrefix, outOfBandSource: outOfBandDataSource)
      } catch {
        self.log.error(
          "Failed to extract association token from URL: \(error.localizedDescription)")
      }
    }
  }

  // MARK: - observation handling
  open func onAssociationRequestReceived(request: URL) {
    // subclasses should override
  }

  open func onStateChange(state: any RadioState) {
    // subclasses should override
  }

  open func onConnection(car: Car) {
    // subclasses should override
  }

  open func onConnectionError(car: Car, error: Error) {
    // subclasses should override
  }

  open func onDisconnection(car: Car) {
    // subclasses should override
  }

  open func onSecureChannelSetup(car: Car) {
    // subclasses should override
  }

  // MARK: - ConnectionManagerAssociationDelegate

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didDiscover anyCar: any AutoPeripheral,
    advertisedName: String?
  ) {
    guard let car = anyCar as? CBPeripheral else {
      fatalError("car expected as CBPeripheral but instead found \(type(of: anyCar))")
    }
    discoveredCars[car.identifier.uuidString] = car
  }

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didConnect peripheral: any AutoPeripheral
  ) {
    // Nothing is using this callback right now, so this is a no-op.
  }

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didDisconnect peripheral: any AutoPeripheral
  ) {
    discoveredCars[peripheral.identifier.uuidString] = nil
  }

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    requiresDisplayOf pairingCode: String
  ) {
  }

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didCompleteAssociationWithCar car: Car
  ) {
  }

  open func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didEncounterError error: Error
  ) {
  }

  // MARK: - LoggingManagerDelegate

  open func loggingManager(_ loggingManager: LoggingManager, didStoreLogsFor car: Car) {
  }

  // MARK: - TrustAgentManagerDelegate

  open func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didCompleteEnrolling car: Car, initiatedFromCar: Bool
  ) {
  }

  open func trustAgentManager(
    _ trustAgentManager: TrustAgentManager,
    didEncounterEnrollingErrorFor car: Car,
    error: TrustAgentManagerError
  ) {
  }

  open func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didUnenroll car: Car, initiatedFromCar: Bool
  ) {
  }

  open func trustAgentManager(_ trustAgentManager: TrustAgentManager, didStartUnlocking car: Car) {
  }

  open func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didSuccessfullyUnlock car: Car
  ) {
  }

  open func trustAgentManager(
    _ trustAgentManager: TrustAgentManager,
    didEncounterUnlockErrorFor car: Car,
    error: TrustAgentManagerError
  ) {
  }
}

// MARK: - Extension helpers

/// Bluetooth value states that the flutter application understands.
private enum BluetoothState: String {
  case error = "0"
  case on = "1"
  case off = "2"
}

extension RadioState {
  /// Converts this `RadioState` to a bluetooth state that the flutter app understands.
  public func toBluetoothState() -> String {
    if isPoweredOn {
      return BluetoothState.on.rawValue
    } else if isPoweredOff {
      return BluetoothState.off.rawValue
    } else if isUnknown {
      return BluetoothState.error.rawValue
    } else {
      // All other states should not map to anything because they do not need to be conveyed back
      // to the flutter app.
      return ""
    }
  }
}
