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

private import AVFoundation
public import AndroidAutoConnectedDeviceManager
private import AndroidAutoLogger
public import CoreBluetooth
@preconcurrency public import Flutter
internal import Foundation
import LocalAuthentication
private import SafariServices
@preconcurrency private import UserNotifications

/// The possible errors that can result from a phone-initiated enrollment in trusted device.
private enum TrustedDeviceEnrollmentError: Int {
  case unknown = 0
  case carNotConnected = 1
  case passcodeNotSet = 2
}

/// This is the class used to setup Flutter method channel, handle and invoke any methods from and
/// to Flutter app.
@MainActor
public class TrustedDeviceMethodChannel: TrustedDeviceModel {

  private static let unlockNotificationIdentifier = "trusted-device-unlock-succeed"
  private static let enrollmentNotificationIdentifier = "trusted-device-enrollment-succeed"
  private static let unenrollmentNotificationIdentifier = "trusted-device-unenrollment"

  /// The prefix that can be combined with a car id to form a key within `UserDefaults` that
  /// stores whether a notification should be shown for a particular car when it is unlocked.
  private static let showUnlockNotificationPrefixKey = "showUnlockNotificationKey"

  private let connectedDeviceMethodChannel: FlutterMethodChannel
  private let trustedDeviceMethodChannel: FlutterMethodChannel
  private let loggingMethodChannel: FlutterMethodChannel
  private let flutterViewController: FlutterViewController

  private let storage = UserDefaults.standard

  private var beaconManager: (any BeaconManager)?
  private var outOfBandAssociationURL: URL? = nil
  // Contains car IDs that are associated as part of SUW flow.
  // This set usually contains zero or one entry.
  private var carsForSetupProfile: Set<String> = []

  /// Whether log file sharing is supported.
  ///
  /// The implementation depends on the share sheet which is supported in iOS 13+.
  private var isLogSharingSupported: Bool {
    return true
  }

  /// The most recently received unlock status for a car
  private enum UnlockStatus: Int {
    /// The status is not known
    case unknown = 0

    /// The unlock is in progress
    case inProgress = 1

    /// The unlock was successful
    case success = 2

    /// An error was encountered during the unlock process
    case error = 3
  }

  /// The possible states that a car can be in.
  private enum CarConnectionStatus: Int {
    /// A car that is associated has been detected and connection is being established.
    case detected = 0

    /// A secure communication channel has been established with an associated car.
    case connected = 1

    /// An associated car has been disconnected.
    case disconnected = 2

    /// An error that requires the user to remove the classic BT bonding in Settings to re-connect.
    case peerRemovedPairingInfo = 3
  }

  public init(_ controller: FlutterViewController) {
    let connectionManager = Self.makeConnectionManager()
    let uuidConfig = connectionManager.uuidConfig

    flutterViewController = controller
    connectedDeviceMethodChannel = FlutterMethodChannel(
      name: FLTConnectedDeviceConstants.channel,
      binaryMessenger: controller.binaryMessenger)
    trustedDeviceMethodChannel = FlutterMethodChannel(
      name: FLTTrustedDeviceConstants.channel,
      binaryMessenger: controller.binaryMessenger)
    loggingMethodChannel = FlutterMethodChannel(
      name: FLTLoggingConstants.channel,
      binaryMessenger: controller.binaryMessenger)

    super.init(connectionManager: connectionManager)

    Task {
      beaconManager = await BeaconManagerFactory().makeBeaconManager(
        connectedCarManager: connectionManager,
        uuidConfig: uuidConfig
      )
    }

    setUpTrustedDeviceCallHandler()
    setUpLoggingCallHandler()
    setUpConnectedDeviceCallHandler()
  }

  private func setUpTrustedDeviceCallHandler() {
    trustedDeviceMethodChannel.setMethodCallHandler(handle)
  }

  nonisolated private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let flutterFunction = SendableFlutterFunction(call: call, result: result)

    Task { @MainActor [weak self] in
      let (call, result) = (flutterFunction.call, flutterFunction.result)
      switch call.method {

      case FLTTrustedDeviceConstants.open_SECURITY_SETTINGS:
        self?.openSettings()

      case FLTTrustedDeviceConstants.enroll_TRUST_AGENT:
        self?.invokeEnrollForTrustAgent(methodCall: call)

      case FLTTrustedDeviceConstants.stop_TRUST_AGENT_ENROLLMENT:
        self?.invokeStopEnrollment(methodCall: call)

      case FLTTrustedDeviceConstants.get_UNLOCK_HISTORY:
        self?.invokeRetrieveUnlockHistory(methodCall: call, result: result)

      case FLTTrustedDeviceConstants.is_TRUSTED_DEVICE_ENROLLED:
        self?.invokeIsTrustedDeviceEnrolled(methodCall: call, result: result)

      case FLTTrustedDeviceConstants.is_DEVICE_UNLOCK_REQUIRED:
        self?.invokeIsDeviceUnlockRequired(methodCall: call, result: result)

      case FLTTrustedDeviceConstants.set_DEVICE_UNLOCK_REQUIRED:
        self?.invokeSetDeviceUnlockRequired(methodCall: call)

      case FLTTrustedDeviceConstants.should_SHOW_UNLOCK_NOTIFICATION:
        self?.invokeShouldShowUnlockNotification(methodCall: call, result: result)

      case FLTTrustedDeviceConstants.set_SHOW_UNLOCK_NOTIFICATION:
        self?.invokeSetShowUnlockNotification(methodCall: call)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func setUpLoggingCallHandler() {
    loggingMethodChannel.setMethodCallHandler { (call, result) in
      Task { @MainActor [weak self] in
        guard let self else { return }

        switch call.method {
        case FLTLoggingConstants.is_LOG_SHARING_SUPPORTED:
          result(self.isLogSharingSupported)

        case FLTLoggingConstants.share_LOGS:
          self.shareLogs(methodCall: call)

        case FLTLoggingConstants.generate_LOG_FILES:
          self.fetchLogFileFromConnectedCars()

        case FLTLoggingConstants.get_LOG_FILE_NAMES:
          self.invokeRetrieveLogFileNames(methodCall: call, result: result)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  private func setUpConnectedDeviceCallHandler() {
    connectedDeviceMethodChannel.setMethodCallHandler { (call, result) in
      Task { @MainActor [weak self] in
        guard let self else { return }

        switch call.method {
        case FLTConnectedDeviceConstants.is_NEW_OOB_DATA_AVAILABLE:
          self.invokeIsNewOobDataAvailable(result: result)

        case FLTConnectedDeviceConstants.is_SETUP_PROFILE:
          self.invokeIsSetupProfile(methodCall: call, result: result)

        case FLTConnectedDeviceConstants.is_BLUETOOTH_ENABLED:
          self.invokeIsBluetoothEnabled(result: result)

        case FLTConnectedDeviceConstants.is_QR_CODE_SUPPORTED: result(true)

        case FLTConnectedDeviceConstants.is_CAMERA_PERMISSION_GRANTED:
          self.invokeIsCameraPermissionGranted(result: result)

        case FLTConnectedDeviceConstants.request_CAMERA_PERMISSION:
          self.invokeRequestCameraPermission(result: result)

        case FLTConnectedDeviceConstants.is_NOTIFICATION_PERMISSION_GRANTED:
          await self.invokeIsNotificationPermissionGranted(result: result)

        case FLTConnectedDeviceConstants.request_NOTIFICATION_PERMISSION:
          self.invokeRequestNotificationPermission()

        case FLTConnectedDeviceConstants.is_BLUETOOTH_PERMISSION_GRANTED:
          self.invokeIsBluetoothPermissionGranted(result: result)

        case FLTConnectedDeviceConstants.is_MANAGED_PROFILE: result(false)

        case FLTConnectedDeviceConstants.scan_FOR_CARS_TO_ASSOCIATE:
          self.scanForCarsToAssociate(methodCall: call)

        case FLTConnectedDeviceConstants.open_APPLICATION_DETAILS_SETTINGS:
          self.openSettings()

        case FLTConnectedDeviceConstants.open_BLUETOOTH_SETTINGS:
          self.openSettings()

        case FLTConnectedDeviceConstants.decode_URI:
          self.invokeHandleURIRequest(methodCall: call, result: result)

        case FLTConnectedDeviceConstants.associate_CAR:
          self.invokeAssociateCar(methodCall: call)

        case FLTConnectedDeviceConstants.get_ASSOCIATED_CARS:
          self.invokeRetrieveAssociatedCars(methodCall: call, result: result)

        case FLTConnectedDeviceConstants.get_CONNECTED_CARS:
          self.invokeRetrieveConnectedCars(methodCall: call, result: result)

        case FLTConnectedDeviceConstants.connect_TO_ASSOCIATED_CARS:
          self.connectionManager.connectToAssociatedCars()

        case FLTConnectedDeviceConstants.clear_CURRENT_ASSOCIATION:
          self.connectionManager.clearCurrentAssociation()
          self.outOfBandAssociationURL = nil

        case FLTConnectedDeviceConstants.clear_ASSOCIATION:
          self.invokeClearAssociation(methodCall: call, result: result)

        case FLTConnectedDeviceConstants.rename_CAR:
          self.invokeRenameCar(methodCall: call, result: result)

        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }

  override public func onAssociationRequestReceived(request: URL) {
    outOfBandAssociationURL = request
  }

  override public func onStateChange(state: any RadioState) {
    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_STATE_CHANGED,
      arguments: [
        FLTConnectedDeviceConstants.connection_MANAGER_STATE_KEY: state.toBluetoothState()
      ],
      methodChannel: connectedDeviceMethodChannel
    )
  }

  override public func onConnection(car: Car) {
    var arguments = car.toDictionary()
    arguments[FLTConnectedDeviceConstants.car_CONNECTION_STATUS_KEY] =
      String(CarConnectionStatus.detected.rawValue)

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_CONNECTION_STATUS_CHANGE,
      arguments: arguments,
      methodChannel: connectedDeviceMethodChannel
    )
  }

  override public func onConnectionError(car: Car, error: Error) {
    self.log("Received \(car) onConnectionError: \(error).")
    guard error is ConnectionError else {
      self.log.error("Unknown connection error \(error) with \(car). Ignored.")
      return
    }

    var arguments = car.toDictionary()
    arguments[FLTConnectedDeviceConstants.car_CONNECTION_STATUS_KEY] =
      String(CarConnectionStatus.peerRemovedPairingInfo.rawValue)

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_CONNECTION_STATUS_CHANGE,
      arguments: arguments,
      methodChannel: connectedDeviceMethodChannel
    )
  }

  override public func onSecureChannelSetup(car: Car) {
    var arguments = car.toDictionary()
    arguments[FLTConnectedDeviceConstants.car_CONNECTION_STATUS_KEY] =
      String(CarConnectionStatus.connected.rawValue)

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_CONNECTION_STATUS_CHANGE,
      arguments: arguments,
      methodChannel: connectedDeviceMethodChannel
    )
  }

  override public func onDisconnection(car: Car) {
    carsForSetupProfile.remove(car.id)

    var arguments = car.toDictionary()
    arguments[FLTConnectedDeviceConstants.car_CONNECTION_STATUS_KEY] =
      String(CarConnectionStatus.disconnected.rawValue)

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_CONNECTION_STATUS_CHANGE,
      arguments: arguments,
      methodChannel: connectedDeviceMethodChannel
    )
  }

  func invokeFlutterMethod(
    _ methodName: String,
    arguments: [String: String]? = nil,
    methodChannel: FlutterMethodChannel
  ) {
    methodChannel.invokeMethod(methodName, arguments: arguments) { result in
      if let error = result as? FlutterError {
        self.log.error(
          """
          invokeMethod failed for method `\(methodName)`
          with error: \(error.message ?? "no error message")
          """
        )
      } else if FlutterMethodNotImplemented.isEqual(result) {
        self.log.error("method `\(methodName)` not implemented")
      } else {
        self.log.debug("Invocation of method `\(methodName)` is successful.")
      }
    }
  }

  /// Provide the available log files to the flutter UI.
  private func invokeRetrieveLogFileNames(methodCall: FlutterMethodCall, result: FlutterResult) {
    let urls = LoggingHandlers.archiver.getLogURLs()
    let fileNames = urls.map { $0.lastPathComponent }
    result(fileNames)
  }

  /// Share the logs the user selected.
  private func shareLogs(methodCall: FlutterMethodCall) {
    guard isLogSharingSupported else {
      log.error("Log sharing is unsupported. Ignoring.")
      return
    }

    guard let fileNameMap = methodCall.arguments as? [String: [String]] else {
      log.error("Trust agent share logs with invalid filenames. Ignoring.")
      return
    }

    guard let fileNames = fileNameMap[FLTLoggingConstants.log_FILES_KEY] else {
      log.error("No filenames selected. Ignoring.")
      return
    }

    if fileNames.isEmpty {
      return
    }

    let urls = LoggingHandlers.archiver.getLogURLs().filter {
      fileNames.contains($0.lastPathComponent)
    }

    // Present the sharing UI for the log files the user selected.
    let activityController = UIActivityViewController(
      activityItems: urls, applicationActivities: nil)
    flutterViewController.present(activityController, animated: true)
  }

  private func fetchLogFileFromConnectedCars() {
    loggingManager.fetchLogFileFromConnectedCars()
  }

  private func scanForCarsToAssociate(methodCall: FlutterMethodCall) {
    discoveredCars = [:]

    let namePrefix = methodCall.arguments as? String ?? ""
    guard let url = outOfBandAssociationURL else {
      connectionManager.scanForCarsToAssociate(namePrefix: namePrefix)
      return
    }
    associateCar(using: url, namePrefix: namePrefix)
  }

  /// Attempts to open the settings page.
  private func openSettings() {
    if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
      UIApplication.shared.open(settingsUrl)
    }
  }

  private func invokeHandleURIRequest(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let argument = methodCall.arguments as? String else {
      log.error("Argument to set URI is not a String. Ignoring.")
      return
    }

    guard let url = URL(string: argument) else {
      log.error("Call to set URI but argument could not be parsed as URL. Ignoring.")
      return
    }

    result(URLLaunchRequestHandler.handle(url, using: self))
  }

  private func invokeAssociateCar(methodCall: FlutterMethodCall) {
    guard connectionManager.state.isPoweredOn else {
      log.error("Associate car method invoked when BLE adapter is not on. Ignoring.")
      return
    }

    guard let uuid = methodCall.arguments as? String else {
      log.error("Associate car method invoked with nil uuid. Ignoring.")
      return
    }

    guard let carToAssociate = discoveredCars[uuid] else {
      log.error(
        "Call to associate a car with UUID \(uuid), but no cars with that UUID found. Ignoring.")
      return
    }

    log.debug("Call to associate car with UUID \(uuid)")

    do {
      try connectionManager.associate(carToAssociate)
    } catch {
      log.error("Association was unsuccessful: \(error.localizedDescription)")
    }
  }

  private func invokeRetrieveConnectedCars(methodCall: FlutterMethodCall, result: FlutterResult) {
    result(connectionManager.securedChannels.map { $0.car.toDictionary() })
  }

  private func invokeRetrieveAssociatedCars(methodCall: FlutterMethodCall, result: FlutterResult) {
    result(connectionManager.associatedCars.map { $0.toDictionary() })
  }

  private func invokeClearAssociation(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let carId = methodCall.arguments as? String else {
      log.error("clearAssociation method invoked with invalid carId. Ignoring.")
      return
    }
    clearConfig(forCarId: carId)
    outOfBandAssociationURL = nil
    connectionManager.clearAssociation(for: Car(id: carId, name: nil))
    result(nil)
  }

  private func invokeEnrollForTrustAgent(methodCall: FlutterMethodCall) {
    guard let car = methodCall.argumentsToCar() else {
      log.error("Trust agent enrollment called with invalid car. Ignoring.")
      return
    }

    do {
      try trustAgentManager.enroll(car)
    } catch {
      log.error("Encountered error during enrollment: \(error.localizedDescription)")

      // Should never be something other than a `TrustAgentManagerError`.
      if let enrollmentError = error as? TrustAgentManagerError {
        handleEnrollingError(enrollmentError, for: car)
      }
    }
  }

  private func invokeRetrieveUnlockHistory(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let car = methodCall.argumentsToCar() else {
      log.error("getUnlockHistory method invoked with invalid car. Ignoring.")
      return
    }

    let unlockHistory = trustAgentManager.unlockHistory(for: car)
    let dateFormatter = ISO8601DateFormatter()

    result(unlockHistory.map { dateFormatter.string(from: $0) })
  }

  private func invokeRenameCar(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let carMap = methodCall.arguments as? [String: String],
      let carId = carMap[FLTConnectedDeviceConstants.car_ID_KEY],
      let name = carMap[FLTConnectedDeviceConstants.car_NAME_KEY]
    else {
      log.error("renameCar method invoked with invalid id or name. Ignoring.")
      return
    }

    result(connectionManager.renameCar(withId: carId, to: name))
  }

  private func invokeIsTrustedDeviceEnrolled(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let car = methodCall.argumentsToCar()
    else {
      log.error("isTrustedDeviceEnrolled method invoked with invalid id or name. Ignoring.")
      return
    }

    result(trustAgentManager.isEnrolled(with: car))
  }

  private func invokeIsNewOobDataAvailable(result: @escaping FlutterResult) {
    log("Requesting if new out of band association token available.")
    guard let url = outOfBandAssociationURL else {
      log("No OOB data available.")
      result(false)
      return
    }
    result(validateUrl(url))
  }

  /// Determines if the `url` is valid to start a new association scan.
  private func validateUrl(_ url: URL) -> Bool {
    do {
      let outOfBandDataSource = try OutOfBandAssociationDataSource(url)
      return !connectionManager.matchesOngoingScanDataSource(
        outOfBandSource: outOfBandDataSource)
    } catch {
      log.error("Failed to extract association token from URL: \(error.localizedDescription)")
      return false
    }
  }

  private func invokeIsBluetoothEnabled(result: @escaping FlutterResult) {
    connectionManager.requestRadioStateAction {
      result($0.isPoweredOn)
    }
  }

  private func invokeIsSetupProfile(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let carId = methodCall.arguments as? String else {
      log.error("isSetupProfile called with invalid car ID. Ignoring.")
      result(false)
      return
    }
    let isSetupProfile = carsForSetupProfile.contains(carId)
    log("\(carId) isSetupProfile: \(isSetupProfile)")
    result(isSetupProfile)
  }

  private func invokeIsCameraPermissionGranted(result: FlutterResult) {
    let status = AVCaptureDevice.authorizationStatus(for: AVMediaType.video)
    result(status == .authorized)
  }

  private func invokeRequestCameraPermission(result: @escaping FlutterResult) {
    let status = AVCaptureDevice.authorizationStatus(for: AVMediaType.video)
    if status == .notDetermined {
      Task {
        self.log.debug("Camera permission is notDetermined; requesting.")
        let granted = await AVCaptureDevice.requestAccess(for: AVMediaType.video)
        self.log.debug("Camera permission granted: \(granted)")
        result(granted)
      }
    }
  }

  private func invokeIsNotificationPermissionGranted(result: @escaping FlutterResult) async {
    let settings = await UNUserNotificationCenter.current().notificationSettings()
    result(settings.authorizationStatus == .authorized)
  }

  private func invokeRequestNotificationPermission() {
    requestNotificationPermission()
  }

  private func invokeIsBluetoothPermissionGranted(result: FlutterResult) {
    if #available(iOS 14, *) {
      result(CBCentralManager.authorization == .allowedAlways)
    } else {
      result(CBCentralManager().authorization == .allowedAlways)
    }
  }

  private func invokeStopEnrollment(methodCall: FlutterMethodCall) {
    guard let car = methodCall.argumentsToCar() else {
      log.error("Trust agent stop enrollment called with invalid car. Ignoring.")
      return
    }
    trustAgentManager.stopEnrollment(for: car)
  }

  private func invokeIsDeviceUnlockRequired(methodCall: FlutterMethodCall, result: FlutterResult) {
    guard let car = methodCall.argumentsToCar() else {
      log.error("IsDeviceUnlockRequired called with invalid car. Ignoring.")
      return
    }
    result(trustAgentManager.isDeviceUnlockRequired(for: car))
  }

  private func invokeSetDeviceUnlockRequired(methodCall: FlutterMethodCall) {
    guard let car = methodCall.argumentsToCar(),
      let arguments = methodCall.arguments as? [String: String],
      let isRequired = arguments[FLTTrustedDeviceConstants.is_DEVICE_UNLOCK_REQUIRED_KEY]
    else {
      log.error("setDeviceUnlockRequired method invoked with invalid arguments. Ignoring.")
      return
    }
    trustAgentManager.setDeviceUnlockRequired((isRequired as NSString).boolValue, for: car)
  }

  private func invokeShouldShowUnlockNotification(
    methodCall: FlutterMethodCall, result: FlutterResult
  ) {
    guard let car = methodCall.argumentsToCar() else {
      log.error("showUnlockNotification called with invalid car. Ignoring.")
      return
    }
    result(shouldShowUnlockNotification(for: car))
  }

  private func invokeSetShowUnlockNotification(methodCall: FlutterMethodCall) {
    guard let car = methodCall.argumentsToCar(),
      let arguments = methodCall.arguments as? [String: String],
      let shouldShow = arguments[FLTTrustedDeviceConstants.should_SHOW_UNLOCK_NOTIFICATION_KEY]
    else {
      log.error("setShowUnlockNotification method invoked with invalid arguments. Ignoring.")
      return
    }
    let shouldShowBoolValue = (shouldShow as NSString).boolValue

    if shouldShowBoolValue {
      showNotificationPermissionDialogIfNeeded()
    }
    setShowUnlockNotification(shouldShowBoolValue, for: car)
  }

  /// Return whether the given car should show a notification when its unlocked.
  private func shouldShowUnlockNotification(for car: Car) -> Bool {
    let key = Self.notificationKey(forCarId: car.id)

    // By default, the notification should be shown unless the user has explicitly overridden it.
    return storage.containsKey(key)
      ? storage.bool(forKey: key)
      : true
  }

  /// Stores in lcoal storage whether the given car should show a notification when it's unlocked.
  private func setShowUnlockNotification(_ shouldShow: Bool, for car: Car) {
    storage.set(shouldShow, forKey: Self.notificationKey(forCarId: car.id))
  }

  /// Clears any stored configuration data for the given car.
  private func clearConfig(forCarId carId: String) {
    storage.removeObject(forKey: Self.notificationKey(forCarId: carId))
  }

  private static func notificationKey(forCarId carId: String) -> String {
    return "\(showUnlockNotificationPrefixKey).\(carId)"
  }

  /// Pop up the system notification permission dialog.
  /// The dialog will not be shown if the permission has been denied before.
  private func requestNotificationPermission() {
    Task {
      self.log("Request Notification Permission")
      do {
        let granted = try await UNUserNotificationCenter.current()
          .requestAuthorization(options: [.alert, .sound, .badge])
        self.log.debug("Notification permission granted: \(granted)")
      } catch {
        self.log.error("Error asking for notification permission: \(error.localizedDescription)")
      }
    }
  }

  private func showNotificationPermissionDialogIfNeeded() {
    Task {
      let settings = await UNUserNotificationCenter.current().notificationSettings()
      switch settings.authorizationStatus {
      case .denied:
        self.showNotificationExplanationDialog(isDenied: true)
      case .notDetermined:
        self.showNotificationExplanationDialog(isDenied: false)
      default:
        self.log.debug(
          "The notification permission status is \(settings.authorizationStatus.rawValue)")
      }
    }
  }

  private func showNotificationExplanationDialog(isDenied: Bool) {
    let alert = UIAlertController(
      title: NSString.localizedUserNotificationString(
        forKey: "notificationPermissionDialogTitle", arguments: nil),
      message: NSString.localizedUserNotificationString(
        forKey: "notificationPermissionDialogText", arguments: nil),
      preferredStyle: .alert)
    alert.addAction(makeAlertAction(forLocalizedKey: "notNowButtonLabel"))

    if isDenied {
      alert.addAction(
        makeAlertAction(
          forLocalizedKey: "settingsButtonLabel",
          handler: { _ in
            self.openSettings()
          }))
    } else {
      alert.addAction(
        makeAlertAction(
          forLocalizedKey: "okButtonLabel",
          handler: { _ in
            self.requestNotificationPermission()
          }))
    }

    Task { @MainActor in
      self.flutterViewController.present(alert, animated: true)
    }
  }

  private func makeAlertAction(
    forLocalizedKey key: String, handler: ((UIAlertAction) -> Void)? = nil
  ) -> UIAlertAction {
    return UIAlertAction(
      title: NSString.localizedUserNotificationString(forKey: key, arguments: nil),
      style: .default,
      handler: handler)

  }

  private func pushUnlockNotification(for car: Car) {
    let defaultCarName = NSString.localizedUserNotificationString(
      forKey: "defaultCarName", arguments: nil)
    let notificationBody = NSString.localizedUserNotificationString(
      forKey: "unlockNotificationContent", arguments: [car.name ?? defaultCarName])
    showNotification(
      body: notificationBody, identifier: TrustedDeviceMethodChannel.unlockNotificationIdentifier)
  }

  private func pushEnrollmentCompletedNotification(for car: Car) {
    let defaultCarName = NSString.localizedUserNotificationString(
      forKey: "defaultCarName", arguments: nil)
    let notificationTitle = NSString.localizedUserNotificationString(
      forKey: "enrollmentNotificationTitle", arguments: nil)
    let notificationBody = NSString.localizedUserNotificationString(
      forKey: "enrollmentNotificationBody", arguments: [car.name ?? defaultCarName])
    showNotification(
      title: notificationTitle, body: notificationBody,
      identifier: TrustedDeviceMethodChannel.enrollmentNotificationIdentifier)
  }

  private func pushUnenrollmentNotification(for car: Car) {
    let defaultCarName = NSString.localizedUserNotificationString(
      forKey: "defaultCarName", arguments: nil)
    let notificationTitle = NSString.localizedUserNotificationString(
      forKey: "unenrollmentNotificationTitle", arguments: nil)
    let notificationBody = NSString.localizedUserNotificationString(
      forKey: "unenrollmentNotificationBody", arguments: [car.name ?? defaultCarName])
    showNotification(
      title: notificationTitle, body: notificationBody,
      identifier: TrustedDeviceMethodChannel.unenrollmentNotificationIdentifier)
  }

  private func showNotification(
    title: String = "", body: String, identifier: String, userInfo: [AnyHashable: Any]? = nil
  ) {
    Task {
      let settings = await UNUserNotificationCenter.current().notificationSettings()
      if settings.authorizationStatus != .authorized {
        self.log.debug("Notification permission not granted.")
        return
      }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      if let userInfo {
        for (key, value) in userInfo {
          content.userInfo[key] = value
        }
      }

      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
      let request = UNNotificationRequest(
        identifier: identifier, content: content, trigger: trigger)

      let center = UNUserNotificationCenter.current()
      try await center.add(request)
    }
  }

  // MARK: - ConnectionManagerAssociationDelegate Overrides

  public override func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didDiscover car: any AutoPeripheral,
    advertisedName: String?
  ) {
    super.connectionManager(connectionManager, didDiscover: car, advertisedName: advertisedName)

    let name = advertisedName ?? car.name ?? ""

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_DISCOVERED,
      arguments: [
        FLTConnectedDeviceConstants.car_NAME_KEY: name,
        FLTConnectedDeviceConstants.car_ID_KEY: car.identifier.uuidString,
      ],
      methodChannel: connectedDeviceMethodChannel
    )
  }

  public override func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didDisconnect peripheral: any AutoPeripheral
  ) {
    super.connectionManager(connectionManager, didDisconnect: peripheral)

    let name = peripheral.name ?? ""
    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_CAR_CONNECTION_STATUS_CHANGE,
      arguments: [
        FLTConnectedDeviceConstants.car_NAME_KEY: name,
        FLTConnectedDeviceConstants.car_ID_KEY: peripheral.identifier.uuidString,
        FLTConnectedDeviceConstants.car_CONNECTION_STATUS_KEY:
          String(CarConnectionStatus.connected.rawValue),
      ],
      methodChannel: connectedDeviceMethodChannel)
  }

  public override func connectionManager(
    _ connectionManager: AnyConnectionManager,
    requiresDisplayOf pairingCode: String
  ) {
    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_PAIRING_CODE_AVAILABLE,
      arguments: [
        FLTConnectedDeviceConstants.pairing_CODE_KEY: pairingCode
      ],
      methodChannel: connectedDeviceMethodChannel)
  }

  public override func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didCompleteAssociationWithCar car: Car
  ) {
    // When association completes, outOfBandAssociationURL (if used) will be cleared.
    // We need to track whether this association session was started as part of SUW so
    // the app knows which UI page to display next, i.e. isSetupProfile.
    if let outOfBandAssociationURL {
      var isSetupProfile = false

      let urlComponents = URLComponents(
        url: outOfBandAssociationURL, resolvingAgainstBaseURL: false)
      let queryValue = urlComponents?.queryItems?.filter(
        { $0.name == URLLaunchRequestHandler.isStartedForSetupProfileQueryKey }
      ).first?.value
      if let queryValue {
        isSetupProfile = Bool(queryValue) ?? false
      }

      if isSetupProfile {
        carsForSetupProfile.insert(car.id)
        log("Associated car \(car.id) isSetupProfile.")
      }
    }

    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_ASSOCIATION_COMPLETED,
      arguments: [
        FLTConnectedDeviceConstants.car_NAME_KEY: car.name ?? "",
        FLTConnectedDeviceConstants.car_ID_KEY: car.id,
      ],
      methodChannel: connectedDeviceMethodChannel)
    outOfBandAssociationURL = nil
  }

  public override func connectionManager(
    _ connectionManager: AnyConnectionManager,
    didEncounterError error: Error
  ) {
    invokeFlutterMethod(
      FLTConnectedDeviceConstants.on_ASSOCIATION_ERROR,
      arguments: [
        FLTConnectedDeviceConstants.association_ERROR_CODE_KEY: error.toAssociationErrorCode()
      ],
      methodChannel: connectedDeviceMethodChannel
    )
  }

  // MARK: - LoggingManagerDelegate

  public override func loggingManager(_ loggingManager: LoggingManager, didStoreLogsFor car: Car) {
    invokeFlutterMethod(
      FLTLoggingConstants.on_LOG_FILES_UPDATED,
      methodChannel: connectedDeviceMethodChannel
    )
  }

  // MARK: - TrustAgentManagerDelegate

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didCompleteEnrolling car: Car, initiatedFromCar: Bool
  ) {
    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_TRUST_AGENT_ENROLLMENT_COMPLETED,
      arguments: car.toDictionary(),
      methodChannel: trustedDeviceMethodChannel
    )

    if initiatedFromCar {
      showNotificationPermissionDialogIfNeeded()
      pushEnrollmentCompletedNotification(for: car)
    }
  }

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager,
    didEncounterEnrollingErrorFor car: Car,
    error: TrustAgentManagerError
  ) {
    handleEnrollingError(error, for: car)
  }

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didUnenroll car: Car, initiatedFromCar: Bool
  ) {
    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_TRUST_AGENT_UNENROLLED,
      arguments: car.toDictionary(),
      methodChannel: trustedDeviceMethodChannel
    )

    if initiatedFromCar {
      showNotificationPermissionDialogIfNeeded()
      pushUnenrollmentNotification(for: car)
    }
  }

  private func handleEnrollingError(_ error: TrustAgentManagerError, for car: Car) {
    let convertedError = String(error.toEnrollmentError().rawValue)
    var arguments = car.toDictionary()
    arguments[FLTTrustedDeviceConstants.trust_AGENT_ENROLLMENT_ERROR_KEY] = convertedError

    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_TRUST_AGENT_ENROLLMENT_ERROR,
      arguments: arguments,
      methodChannel: trustedDeviceMethodChannel
    )
  }

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didStartUnlocking car: Car
  ) {
    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_UNLOCK_STATUS_CHANGED,
      arguments: [
        FLTConnectedDeviceConstants.car_ID_KEY: car.id,
        FLTTrustedDeviceConstants.unlock_STATUS_KEY: String(UnlockStatus.inProgress.rawValue),
      ],
      methodChannel: trustedDeviceMethodChannel
    )
  }

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager, didSuccessfullyUnlock car: Car
  ) {
    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_UNLOCK_STATUS_CHANGED,
      arguments: [
        FLTConnectedDeviceConstants.car_ID_KEY: car.id,
        FLTTrustedDeviceConstants.unlock_STATUS_KEY: String(UnlockStatus.success.rawValue),
      ],
      methodChannel: trustedDeviceMethodChannel
    )

    if shouldShowUnlockNotification(for: car) {
      pushUnlockNotification(for: car)
    }
  }

  public override func trustAgentManager(
    _ trustAgentManager: TrustAgentManager,
    didEncounterUnlockErrorFor car: Car,
    error: TrustAgentManagerError
  ) {
    invokeFlutterMethod(
      FLTTrustedDeviceConstants.on_UNLOCK_STATUS_CHANGED,
      arguments: [
        FLTConnectedDeviceConstants.car_ID_KEY: car.id,
        FLTTrustedDeviceConstants.unlock_STATUS_KEY: String(UnlockStatus.error.rawValue),
      ],
      methodChannel: trustedDeviceMethodChannel
    )
  }

}

// MARK: - Extension helpers

extension UserDefaults {
  /// Returns `true` if the given key has a value mapped to it in `UserDefaults`.
  func containsKey(_ key: String) -> Bool {
    return object(forKey: key) != nil
  }
}

extension Car {
  /// Converts the current `Car` object to a dictionary.
  ///
  /// - Returns: A dictionary representation of the `Car`.
  fileprivate func toDictionary() -> [String: String] {
    return [
      FLTConnectedDeviceConstants.car_ID_KEY: id,
      FLTConnectedDeviceConstants.car_NAME_KEY: name ?? "",
    ]
  }
}

extension FlutterMethodCall {
  /// Attempts to cast thet arguments of this current method call as a `Car` object.
  ///
  /// - Returns: A `Car` object from the arguments of `nil` if a conversion is not possible.
  fileprivate func argumentsToCar() -> Car? {
    guard let carMap = arguments as? [String: String],
      let carId = carMap[FLTConnectedDeviceConstants.car_ID_KEY],
      let name = carMap[FLTConnectedDeviceConstants.car_NAME_KEY]
    else {
      return nil
    }

    return Car(id: carId, name: name)
  }
}

extension TrustAgentManagerError {
  fileprivate func toEnrollmentError() -> TrustedDeviceEnrollmentError {
    switch self {
    case .carNotConnected:
      return .carNotConnected
    case .passcodeNotSet:
      return .passcodeNotSet
    default:
      // There's currently no need for the app to know the exact details of any other errors.
      return .unknown
    }
  }
}

/// This enum exists as a level of indirection for an `AssociationError` so that it can be
/// abstracted away and passed up to the Flutter layer.
///
/// Not all `AssociationError`s are represented here; just the ones that Flutter cares about.
private enum AssociationErrorCode: String {
  case unknown = "0"
  case peerRemovedOnCar = "1"
}

extension AssociationError {
  /// Converts this `AssociationError` to its equivalent `AssociationErrorCode` string
  /// representation.
  fileprivate func toAssociationErrorCode() -> String {
    switch self {
    case .peerRemovedPairingInfo:
      return AssociationErrorCode.peerRemovedOnCar.rawValue
    default:
      return AssociationErrorCode.unknown.rawValue
    }
  }
}

extension Error {
  /// Converts this `Error` to its equivalent `AssociationErrorCode` string representation.
  fileprivate func toAssociationErrorCode() -> String {
    guard let associationError = self as? AssociationError else {
      return AssociationErrorCode.unknown.rawValue
    }
    return associationError.toAssociationErrorCode()
  }
}
