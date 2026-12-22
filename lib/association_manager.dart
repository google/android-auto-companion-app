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

import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/models/association_data.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;

/// Keeps track of ongoing associations and exposes methods that allow the
/// caller to start and stop an association attempt.
class AssociationManager extends AssociationCallback {
  final ConnectionManager _connectionManager;
  final _callbacks = <AssociationDataCallback>[];

  /// The backing object for [data]. This value ensures that that value can
  /// only be set from within this class.
  AssociationData? _data;

  /// The current data the represents what state this association is in or
  /// `null` if there is no ongoing association.
  ///
  /// Only one association can be ongoing at a time.
  AssociationData? get data => _data;

  /// Initializes an [AssociationManager] that will delegate functionality to
  /// the given [ConnectionManager].
  AssociationManager(ConnectionManager manager) : _connectionManager = manager {
    _connectionManager.registerAssociationCallback(this);
  }

  /// Starts scanning for cars that are advertising, prepending the given
  /// [namePrefix] to the name of discovered cars.
  void scanForCarsToAssociate(String namePrefix) {
    _connectionManager.invokeMethod(
      connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
      namePrefix,
    );
  }

  /// Cancels any ongoing association attempts and removes data associated with
  /// that attempt.
  void clearCurrentAssociation() {
    final data = AssociationData(state: AssociationState.cancelled);
    _data = data;
    _connectionManager.invokeMethod(
      connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
    );

    for (final callback in _callbacks) {
      callback.onAssociationDataChanged(data);
    }
  }

  /// Starts an association attempt with the given [Car].
  ///
  /// The various states of associating are communicated to the
  /// [AssociationDataCallback]s that are set on this class.
  void associateCar(Car car) {
    final data = AssociationData(state: AssociationState.handshaking);
    _data = data;
    _connectionManager.invokeMethod(
      connected_device_constants.ASSOCIATE_CAR,
      car.id,
    );

    for (final callbacks in _callbacks) {
      callbacks.onAssociationDataChanged(data);
    }
  }

  /// Registers the given [AssociationDataCallback] to be notified of various
  /// changes in association state.
  void registerCallback(AssociationDataCallback callback) {
    _callbacks.add(callback);
  }

  /// Removes the given [AssociationDataCallback] from being notified of
  /// changes in association state.
  void unregisterCallback(AssociationDataCallback callback) {
    _callbacks.remove(callback);
  }

  /// Returns `true` if the association request is started by SUW setup
  /// profile flow. Returns `false` if there is no on-going association or
  /// during a normal association flow.
  Future<bool> isSetupProfile(Car car) async {
    return await _connectionManager.invokeMethod(
      connected_device_constants.IS_SETUP_PROFILE,
      car.id,
    );
  }

  @override
  void onAssociationStarted() {
    final data = AssociationData(state: AssociationState.handshaking);
    _data = data;

    for (final callback in _callbacks) {
      callback.onAssociationDataChanged(data);
    }
  }

  @override
  void onPairingCodeAvailable(String pairingCode) {
    if (_data == null) {
      onAssociationError(AssociationError.unknown);
      return;
    }

    final data = AssociationData(
      state: AssociationState.pinConfirmation,
      car: _data?.car,
      pairingCode: pairingCode,
    );
    _data = data;

    for (final callback in _callbacks) {
      callback.onAssociationDataChanged(data);
    }
  }

  @override
  void onAssociationCompleted(Car car) {
    final data = AssociationData(car: car, state: AssociationState.associated);
    _data = data;

    for (final callback in _callbacks) {
      callback.onAssociationDataChanged(data);
    }
  }

  @override
  void onAssociationError(AssociationError error) {
    final data = AssociationData(state: AssociationState.error, error: error);
    _data = data;

    for (final callback in _callbacks) {
      callback.onAssociationDataChanged(data);
    }
  }
}

/// Callback that will be notified of changes in association state.
abstract class AssociationDataCallback {
  /// Invoked when the state of association has changed to be the given
  /// [state].
  void onAssociationDataChanged(AssociationData data);
}
