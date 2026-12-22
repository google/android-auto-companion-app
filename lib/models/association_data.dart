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

/// The possible states that association can be in.
enum AssociationState {
  /// The car and phone are exchanging the necessary information to associate.
  handshaking,

  /// The car and phone require user confirmation of a visual PIN.
  pinConfirmation,

  /// The car and phone have successfully associated.
  associated,

  /// There was an error during association.
  error,

  /// The association attempt was cancelled.
  cancelled,
}

/// Represents the data that indicate what state an association is in.
class AssociationData {
  /// The current state of association.
  final AssociationState state;

  /// An error that occurred.
  ///
  /// This value will be non-`null` only when the [state] is
  /// [AssociationState.error].
  final AssociationError? error;

  /// The car that has been associated.
  ///
  /// This value will be non-`null` only when the [state] is
  /// [AssociationState.associated].
  final Car? car;

  /// The current pairing pin or `null` if no PIN has been derived. This value
  /// will be non-`null` only when the [state] is
  /// [AssociationState.pinConfirmation].
  final String? pairingCode;

  /// Creates the data representing the current state of association.
  ///
  /// There are a couple requirements to this constructor:
  /// - If the [state] is [AssociationState.pinConfirmation], then the supplied
  ///   [pairingCode] must be non-`null`.
  /// - [car] must be non-`null` if the [state] is
  ///   [AssociationState.associated].
  AssociationData({
    required this.state,
    this.car,
    this.pairingCode,
    this.error,
  }) {
    assert(pairingCode != null || state != AssociationState.pinConfirmation);
    assert(car != null || state != AssociationState.associated);
    assert(error != null || state != AssociationState.error);
  }

  @override
  bool operator ==(Object anotherState) {
    if (identical(this, anotherState)) {
      return true;
    }

    return anotherState is AssociationData &&
        anotherState.state == state &&
        anotherState.error == error &&
        anotherState.car == car &&
        anotherState.pairingCode == pairingCode;
  }

  @override
  int get hashCode => Object.hash(state, error, car, pairingCode);
}
