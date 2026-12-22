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

import 'dart:developer';

import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/method_channel_handler.dart';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;

/// Value that maps to the `RawAssociationError` on the native channels.
const _peerRemovedOnCarError = '1';


/// This is a singleton method channel used to communicate between the Flutter
/// UI and phone connected device library. This method channel should be able to
/// call method in phone library and also handle method calls from phone's
/// platform.
class ConnectionManager extends MethodChannelHandler {
  final _associationCallbacks = <AssociationCallback>[];
  final _discoveryCallbacks = <DiscoveryCallback>[];
  final _connectionCallbacks = <ConnectionCallback>[];
  final _bluetoothCallbacks = <BluetoothStateCallback>[];
  FeatureCompletedListener? _featureCompletedListener;

  ConnectionManager()
    : super(MethodChannel(connected_device_constants.channel)) {
    // Internally, the ConnectionManager is the method handler.
    methodChannel.setMethodCallHandler((MethodCall call) async {
      switch (call.method) {
        case connected_device_constants.ON_STATE_CHANGED:
          // Iterate through our connection manager callback list and notify
          // them.
          for (final callback in _bluetoothCallbacks) {
            callback.onBluetoothStateChanged(
              call.arguments[connected_device_constants
                  .CONNECTION_MANAGER_STATE_KEY],
            );
          }
        case connected_device_constants.ON_DISCOVERY_ERROR:
          for (final callback in _discoveryCallbacks) {
            callback.onDiscoveryError();
          }

        case connected_device_constants.ON_ASSOCIATION_DISCOVERY_FAILED:
          for (final callback in _discoveryCallbacks) {
            callback.onDiscoveryFailed();
          }
        case connected_device_constants.ON_CAR_DISCOVERED:
          for (final callback in _discoveryCallbacks) {
            callback.onCarDiscovered(argumentsToCar(call));
          }
        case connected_device_constants.ON_CAR_CONNECTION_STATUS_CHANGE:
          // The status is passed as a String. Convert to an int and index to
          // get the right enum value.
          final connectionStatus =
              CarConnectionStatus.values[int.parse(
                call.arguments[connected_device_constants
                    .CAR_CONNECTION_STATUS_KEY],
              )];

          for (final callback in _connectionCallbacks) {
            callback.onCarConnectionStatusChange(
              call.arguments[connected_device_constants.CAR_ID_KEY],
              connectionStatus,
            );
          }
        case connected_device_constants.ON_PAIRING_CODE_AVAILABLE:
          for (final callback in _associationCallbacks) {
            callback.onPairingCodeAvailable(
              call.arguments[connected_device_constants.PAIRING_CODE_KEY],
            );
          }
        case connected_device_constants.ON_ASSOCIATION_COMPLETED:
          for (final callback in _associationCallbacks) {
            callback.onAssociationCompleted(argumentsToCar(call));
          }
        case connected_device_constants.ON_ASSOCIATION_ERROR:
          for (final callback in _associationCallbacks) {
            callback.onAssociationError(_argumentsToAssociationError(call));
          }
        case connected_device_constants.ON_ASSOCIATION_STARTED:
          for (final callback in _associationCallbacks) {
            callback.onAssociationStarted();
          }
        case connected_device_constants.ON_SUW_FEATURE_SETUP_COMPLETED:
          _featureCompletedListener?.onFeatureCompleted();
        default:
          throw MissingPluginException();
      }
    });
  }

  /// Register the association callbacks when there are updates during the
  /// association process.
  void registerAssociationCallback(AssociationCallback callback) {
    _associationCallbacks.add(callback);
  }

  /// Register the connection callbacks when there are updated during the
  /// connection process.
  void registerConnectionCallback(ConnectionCallback callback) {
    _connectionCallbacks.add(callback);
  }

  /// Register the discovery callbacks when there are updated during the
  /// discovery process.
  void registerDiscoveryCallback(DiscoveryCallback callback) {
    _discoveryCallbacks.add(callback);
  }

  void unregisterAssociationCallback(AssociationCallback callback) {
    _associationCallbacks.remove(callback);
  }

  void unregisterDiscoveryCallback(DiscoveryCallback callback) {
    _discoveryCallbacks.remove(callback);
  }

  void unregisterConnectionCallback(ConnectionCallback callback) {
    _connectionCallbacks.remove(callback);
  }

  /// Sets the given [listener] to be notified of completion status for
  /// features.
  ///
  /// Passing `null` will clear any set listeners.
  void setFeatureSetupCompletedListener(FeatureCompletedListener? listener) {
    _featureCompletedListener = listener;
  }

  /// Adds the callback to be notified when Bluetooth state has changed.
  void registerBluetoothStateCallback(BluetoothStateCallback callback) {
    _bluetoothCallbacks.add(callback);
  }

  /// Removes the given callback from being notified when Bluetooth state has
  /// changed.
  void unregisterBluetoothStateCallback(BluetoothStateCallback callback) {
    _bluetoothCallbacks.remove(callback);
  }

  /// Returns 'true' if Bluetooth is enabled.
  ///
  /// If this value is true, then the connection manager can be used to scan for
  /// and connect to cars.
  Future<bool> get isBluetoothEnabled =>
      invokeMethod(connected_device_constants.IS_BLUETOOTH_ENABLED);

  Future<bool> get isBluetoothPermissionGranted =>
      invokeMethod(connected_device_constants.IS_BLUETOOTH_PERMISSION_GRANTED);

  /// Returns 'true' if new out of band data is available from the platform.
  Future<bool> get isNewOobDataAvailable =>
      invokeMethod(connected_device_constants.IS_NEW_OOB_DATA_AVAILABLE);

  /// Returns 'true' if camera permission is granted.
  Future<bool> get isCameraPermissionGranted =>
      invokeMethod(connected_device_constants.IS_CAMERA_PERMISSION_GRANTED);

  /// Requests camera permission. Returns 'true' if it was granted.
  Future<bool> requestCameraPermission() =>
      invokeMethod(connected_device_constants.REQUEST_CAMERA_PERMISSION);

  /// Returns 'true' if notification permission is granted.
  Future<bool> get isNotificationPermissionGranted => invokeMethod(
    connected_device_constants.IS_NOTIFICATION_PERMISSION_GRANTED,
  );

  /// Requests notification permission.
  void requestNotificationPermission() =>
      invokeMethod(connected_device_constants.REQUEST_NOTIFICATION_PERMISSION);

  /// Returns 'true' if the app is running in a managed profile on Android.
  Future<bool> isManagedProfile() =>
      invokeMethod(connected_device_constants.IS_MANAGED_PROFILE);

  /// Decodes URI and returns its action, indicated by the last path segment.
  ///
  /// Returns 'null' if the action is not supported.
  ///
  /// The URI can be obtained by scanning a QR code.
  Future<UriAction?> decodeUri(Uri uri) async {
    final handled = await methodChannel.invokeMethod(
      connected_device_constants.DECODE_URI,
      uri.toString(),
    );
    if (!handled) {
      log('URI $uri was not handled. Ignored.');
      return null;
    }

    final action = uri.pathSegments.last;
    final uriAction = _uriActionFromString(action);
    log('Converted $action to $uriAction.');
    return uriAction;
  }

  /// Parses action as UriAction enum.
  ///
  /// Returns `null` if action isn't mapped to a UriAction value.
  UriAction? _uriActionFromString(String? action) {
    if (action == null) {
      return null;
    }

    return UriAction.values.firstWhereOrNull(
      (uriAction) => uriAction.toString() == 'UriAction.$action',
    );
  }

  /// Returns 'true' if scanning QR code is supported.
  ///
  /// NOTE: this API only indicates whether the native side supports QR code
  /// as a feature; it does not indicate whether the prerequisites such as
  /// permissions are satisfied.
  Future<bool> get isQrCodeSupported =>
      invokeMethod(connected_device_constants.IS_QR_CODE_SUPPORTED);

  /// Opens system application details setting of native platform.
  void openApplicationDetailsSettings() {
    invokeMethod(connected_device_constants.OPEN_APPLICATION_DETAILS_SETTINGS);
  }

  void openBluetoothSettings() {
    invokeMethod(connected_device_constants.OPEN_BLUETOOTH_SETTINGS);
  }

  /// Returns the list of cars that are currently associated with the current
  /// device.
  Future<List<Car>> fetchAssociatedCars() async {
    try {
      return await _invokeListMethod(
        connected_device_constants.GET_ASSOCIATED_CARS,
      );
    } on PlatformException catch (e) {
      log("Failed to fetch associated cars with error: '${e.message}'.");
      return <Car>[];
    }
  }

  /// Returns the list of cars that are currently connected to this device.
  ///
  /// This list is a subset of the list returned by [fetchAssociatedCars] since
  /// a car can only be connected if it is associated.
  Future<List<Car>> fetchConnectedCars() async {
    try {
      return await _invokeListMethod(
        connected_device_constants.GET_CONNECTED_CARS,
      );
    } on PlatformException catch (e) {
      log("Failed to fetch associated cars with error: '${e.message}'.");
      return <Car>[];
    }
  }

  /// Invokes a native method of [methodName] that will return a list of [Car]s.
  Future<List<Car>> _invokeListMethod(String methodName) async {
    final associatedCars = await methodChannel
        .invokeListMethod<Map<dynamic, dynamic>>(methodName);

    if (associatedCars == null) {
      return [];
    }

    return associatedCars
        .map(
          (carMap) => Car(
            carMap[connected_device_constants.CAR_ID_KEY],
            carMap[connected_device_constants.CAR_NAME_KEY],
          ),
        )
        .toList();
  }

  /// Starts a connection to any cars that have already been associated.
  ///
  /// Once connected, all features that have been enabled for that car will
  /// be stated. For example, trusted device, which unlocks a remote head unit.
  void connectToAssociatedCars() {
    invokeMethod(connected_device_constants.CONNECT_TO_ASSOCIATED_CARS);
  }

  /// Clears an existing association.
  ///
  /// Wait for this method to finish before calling other methods that
  /// retrieve or update the association status, such as [fetchAssociatedCars].
  Future<void> clearAssociation(String carId) async => methodChannel
      .invokeMethod(connected_device_constants.CLEAR_ASSOCIATION, carId);

  /// Renames an associated car based on its id.
  ///
  /// Returns `true` if the rename was successful. This will not be successful
  /// if the `carId` does not correspond to an associated car.
  Future<bool> renameCar(String carId, String name) => invokeMethodWithCar(
    connected_device_constants.RENAME_CAR,
    Car(carId, name),
  );

  /// Looks for valid arguments on the given [call] and converts them to
  /// to an [Association] error based on the defined constant error values.
  AssociationError _argumentsToAssociationError(MethodCall call) {
    final arguments = call.arguments;
    if (arguments is! Map) {
      return AssociationError.unknown;
    }
    final errorCode =
        arguments[connected_device_constants.ASSOCIATION_ERROR_CODE_KEY];
    return errorCode == _peerRemovedOnCarError
        ? AssociationError.peerRemovedOnCar
        : AssociationError.unknown;
  }
}

/// Callbacks for events that occur during the association process.
abstract class AssociationCallback {
  /// Called when a car is selected by the user and the association is started.
  void onAssociationStarted();

  /// Called when a pairing code is available and should be shown to the user.
  void onPairingCodeAvailable(String pairingCode);

  /// Called when association has been completed successfully.
  void onAssociationCompleted(Car car);

  /// Called when an unrecoverable error has occurred during association.
  void onAssociationError(AssociationError error);
}

/// The possible connection states that an associated car can be in.
enum CarConnectionStatus {
  /// Indicates that the car and phone have discovered each other and are
  /// attempting to set up a secure communication channel.
  detected,

  /// Indicates that the car and phone have set up a secure communication
  /// channel.
  connected,

  /// Indicates that a car and phone have disconnected from each other.
  disconnected,

  /// An error that indicates the user needs to remove the classic BT bonding in
  /// Settings to re-connect.
  peerRemovedPairingInfo,
}


/// The action of a URI, indicated by the last segment of the URI path.
enum UriAction { associate }

/// Callback for when the state of Bluetooth has changed.
abstract class BluetoothStateCallback {
  /// Called when the Bluetooth status has changed to the given [state].
  ///
  /// The string value of [state] will match one of the values in
  /// [BluetoothState].
  void onBluetoothStateChanged(String state);
}

/// Callbacks for connection events.
abstract class ConnectionCallback {
  /// Called when a car's connection status has changed to the indicated
  /// [status].
  void onCarConnectionStatusChange(String carId, CarConnectionStatus status);
}

/// Callbacks for discovery events.
abstract class DiscoveryCallback {
  /// Called when a new car that can be associated has been discovered.
  void onCarDiscovered(Car car);

  /// Called when an unrecoverable discovery error has occurred during
  /// association.
  /// Currently restart the bluetooth is the only recovery method.
  void onDiscoveryError();

  /// Called if the discovery failed.
  void onDiscoveryFailed();
}

/// Listener which notifies feature completed event.
abstract class FeatureCompletedListener {
  //   error page on failure.
  /// Invoked when feature setup is completed.
  void onFeatureCompleted();
}
