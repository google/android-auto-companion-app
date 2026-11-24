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
import 'package:android_auto_companion/models/association_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Association data ', () {
    testWidgets('state equality', (_) async {
      final data1 = AssociationData(state: AssociationState.handshaking);
      final data2 = AssociationData(state: AssociationState.handshaking);
      expect(data1 == data2, true);
      expect(data1.hashCode == data2.hashCode, true);
    });

    testWidgets('state inequality', (_) async {
      final data1 = AssociationData(state: AssociationState.cancelled);
      final data2 = AssociationData(state: AssociationState.handshaking);
      expect(data1 == data2, false);
    });

    testWidgets('car equality', (_) async {
      final car = Car('id', 'name');
      final data1 = AssociationData(
        state: AssociationState.handshaking,
        car: car,
      );

      final data2 = AssociationData(
        state: AssociationState.handshaking,
        car: car,
      );

      expect(data1 == data2, true);
      expect(data1.hashCode == data2.hashCode, true);
    });

    testWidgets('car inequality', (_) async {
      final data1 = AssociationData(
        state: AssociationState.associated,
        car: Car('id1', 'name1'),
      );

      final data2 = AssociationData(
        state: AssociationState.associated,
        car: Car('id2', 'name2'),
      );

      expect(data1 == data2, false);
    });

    testWidgets('pairing code equality', (_) async {
      final pairingCode = '123';
      final data1 = AssociationData(
        state: AssociationState.pinConfirmation,
        pairingCode: pairingCode,
      );

      final data2 = AssociationData(
        state: AssociationState.pinConfirmation,
        pairingCode: pairingCode,
      );

      expect(data1 == data2, true);
      expect(data1.hashCode == data2.hashCode, true);
    });

    testWidgets('pairing code inequality', (_) async {
      final data1 = AssociationData(
        state: AssociationState.pinConfirmation,
        pairingCode: '123',
      );

      final data2 = AssociationData(
        state: AssociationState.pinConfirmation,
        pairingCode: '456',
      );

      expect(data1 == data2, false);
    });

    testWidgets('error equality', (_) async {
      final data1 = AssociationData(
        state: AssociationState.error,
        error: AssociationError.peerRemovedOnCar,
      );

      final data2 = AssociationData(
        state: AssociationState.error,
        error: AssociationError.peerRemovedOnCar,
      );

      expect(data1 == data2, true);
      expect(data1.hashCode == data2.hashCode, true);
    });

    testWidgets('error code inequality', (_) async {
      final data1 = AssociationData(
        state: AssociationState.error,
        error: AssociationError.unknown,
      );

      final data2 = AssociationData(
        state: AssociationState.error,
        error: AssociationError.peerRemovedOnCar,
      );

      expect(data1 == data2, false);
    });

    testWidgets(
      'throws error if pairing code empty and state is pin confirmation',
      (_) async {
        expect(
          () => AssociationData(state: AssociationState.pinConfirmation),
          throwsAssertionError,
        );
      },
    );

    testWidgets('throws error if car empty and state is associated', (_) async {
      expect(
        () => AssociationData(state: AssociationState.associated),
        throwsAssertionError,
      );
    });

    testWidgets('throws error if error empty and state is error', (_) async {
      expect(
        () => AssociationData(state: AssociationState.error),
        throwsAssertionError,
      );
    });
  });
}
