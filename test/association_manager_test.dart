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
import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/models/association_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'association_manager_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<ConnectionManager>(),
  MockSpec<AssociationDataCallback>(),
])
void main() {
  group('Association manager ', () {
    late ConnectionManager _connectionManager;
    late AssociationManager _associationManager;
    late AssociationDataCallback _callback;

    void mockIsSetupProfile(bool isSetupProfile) {
      when(
        _connectionManager.invokeMethod(
          connected_device_constants.IS_SETUP_PROFILE,
          any,
        ),
      ).thenAnswer((_) async => isSetupProfile);
    }

    /// Sets up stubs for the [MockConnectionManager] so that there are valid
    /// return results.
    void _setUpMockConnectionManager() {
      when(
        _connectionManager.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      ).thenAnswer((_) async => true);
      when(
        _connectionManager.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      ).thenAnswer((_) async => true);
      when(
        _connectionManager.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          any,
        ),
      ).thenAnswer((_) async => true);
    }

    setUp(() {
      _callback = MockAssociationDataCallback();
      _connectionManager = MockConnectionManager();
      _associationManager = AssociationManager(_connectionManager)
        ..registerCallback(_callback);

      _setUpMockConnectionManager();

      mockIsSetupProfile(false);
    });

    testWidgets('registers itself as association callback', (_) async {
      verify(
        _connectionManager.registerAssociationCallback(_associationManager),
      );
    });

    testWidgets('invokes scan for car method', (_) async {
      final namePrefix = 'namePrefix';
      _associationManager.scanForCarsToAssociate(namePrefix);

      verify(
        _connectionManager.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          namePrefix,
        ),
      );
    });

    testWidgets('invokes clear current association method', (_) async {
      _associationManager.clearCurrentAssociation();

      verify(
        _connectionManager.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      );
    });

    testWidgets('notifies callbacks when association cleared', (_) async {
      _associationManager.clearCurrentAssociation();

      final expectedData = AssociationData(state: AssociationState.cancelled);
      verify(_callback.onAssociationDataChanged(expectedData));
    });

    testWidgets('invokes associate car method', (_) async {
      final car = Car('id', 'name');
      _associationManager.associateCar(car);

      verify(
        _connectionManager.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          car.id,
        ),
      );
    });

    testWidgets('notifies callback when associateCar called', (_) async {
      _associationManager.associateCar(Car('id', 'name'));

      final expectedData = AssociationData(state: AssociationState.handshaking);
      verify(_callback.onAssociationDataChanged(expectedData));
    });

    testWidgets('returned value of isSetupProfile', (_) async {
      final car = Car('id', 'name');
      _associationManager.associateCar(car);
      mockIsSetupProfile(true);
      expect(await _associationManager.isSetupProfile(car), true);

      mockIsSetupProfile(false);
      expect(await _associationManager.isSetupProfile(car), false);
    });

    testWidgets('notifies callback when association starts', (_) async {
      _associationManager.onAssociationStarted();

      final expectedData = AssociationData(state: AssociationState.handshaking);
      verify(_callback.onAssociationDataChanged(expectedData));
    });

    testWidgets(
      'notifies callback when pairing code available after association '
      'started',
      (_) async {
        _associationManager.onAssociationStarted();

        final pairingCode = '123';
        _associationManager.onPairingCodeAvailable(pairingCode);

        final expectedData = AssociationData(
          state: AssociationState.pinConfirmation,
          pairingCode: pairingCode,
        );
        verify(_callback.onAssociationDataChanged(expectedData));
      },
    );

    testWidgets(
      'notifies callback when pairing code available after associate car',
      (_) async {
        final car = Car('id', 'name');
        _associationManager.associateCar(car);

        final pairingCode = '123';
        _associationManager.onPairingCodeAvailable(pairingCode);

        final expectedData = AssociationData(
          state: AssociationState.pinConfirmation,
          pairingCode: pairingCode,
        );
        verify(_callback.onAssociationDataChanged(expectedData));
      },
    );

    testWidgets('notifies callback of error if pairing code available but no '
        'association started or requested', (_) async {
      _associationManager.onPairingCodeAvailable('123');

      final expectedData = AssociationData(
        state: AssociationState.error,
        error: AssociationError.unknown,
      );
      verify(_callback.onAssociationDataChanged(expectedData));
    });

    testWidgets('notifies callback when association completed', (_) async {
      final car = Car('id', 'name');
      _associationManager.onAssociationCompleted(car);

      final expectedData = AssociationData(
        state: AssociationState.associated,
        car: car,
      );
      verify(_callback.onAssociationDataChanged(expectedData));
    });

    testWidgets('notifies callback on association error', (_) async {
      for (final error in AssociationError.values) {
        _associationManager.onAssociationError(error);

        final expectedData = AssociationData(
          state: AssociationState.error,
          error: error,
        );
        verify(_callback.onAssociationDataChanged(expectedData));
      }
    });
  });
}
