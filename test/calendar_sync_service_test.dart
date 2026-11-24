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

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/calendar_sync_constants.dart'
    as constants;
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:android_auto_companion/calendar_view_data.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'calendar_sync_service_test.mocks.dart';

@GenerateMocks([MethodChannel])
void main() {
  final carId = 'SomeCarId';
  final calendarData1 = CalendarViewData('calId1', 'some title');
  final calendarData2 = CalendarViewData('calId2', 'other title');
  final calendars = [calendarData1, calendarData2];

  late CalendarSyncService service;
  late MethodChannel mockMethodChannel;

  setUp(() {
    mockMethodChannel = MockMethodChannel();
    service = CalendarSyncService(methodChannel: mockMethodChannel);
  });

  group(CalendarSyncService, () {
    test('hasPermissions() with granted permissions', () async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_HAS_PERMISSIONS))
          .thenAnswer((_) async => true);

      final result = await service.hasPermissions();
      expect(result, true);
      verify(mockMethodChannel.invokeMethod(constants.METHOD_HAS_PERMISSIONS));
    });

    test('hasPermissions() without granted permissions', () async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_HAS_PERMISSIONS))
          .thenAnswer((_) async => false);

      final result = await service.hasPermissions();
      expect(result, false);
      verify(mockMethodChannel.invokeMethod(constants.METHOD_HAS_PERMISSIONS));
    });

    test('requestPermissions() returns with grant', () async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_REQUEST_PERMISSIONS))
          .thenAnswer((_) async => true);

      final granted = await service.requestPermissions();
      expect(granted, true);

      verify(
        mockMethodChannel.invokeMethod(constants.METHOD_REQUEST_PERMISSIONS),
      );
    });

    test('requestPermissions() returns with denial', () async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_REQUEST_PERMISSIONS))
          .thenAnswer((_) async => false);

      final granted = await service.requestPermissions();
      expect(granted, false);

      verify(
        mockMethodChannel.invokeMethod(constants.METHOD_REQUEST_PERMISSIONS),
      );
    });

    test('retrieveCalendars()', () async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS))
          .thenAnswer(
            (_) async =>
                json.encode(calendars.map((cal) => cal.toJson()).toList()),
          );

      final result = await service.fetchCalendars();

      verify(
        mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS),
      );
      expect(result, calendars);
    });

    group('car-specific configuration', () {
      test('isCarEnabled() returns true for an enabled car', () async {
        const isEnabled = true;
        when(
          mockMethodChannel.invokeMethod(
            constants.METHOD_IS_CAR_ENABLED,
            carId,
          ),
        ).thenAnswer((_) async => isEnabled);

        final result = await service.isCarEnabled(carId: carId);

        verify(
          mockMethodChannel.invokeMethod(
            constants.METHOD_IS_CAR_ENABLED,
            carId,
          ),
        );
        expect(result, isEnabled);
      });

      test('isCarEnabled() returns false for a disabled car', () async {
        const enabled = false;
        when(
          mockMethodChannel.invokeMethod(
            constants.METHOD_IS_CAR_ENABLED,
            carId,
          ),
        ).thenAnswer((_) async => enabled);

        final result = await service.isCarEnabled(carId: carId);

        verify(
          mockMethodChannel.invokeMethod(
            constants.METHOD_IS_CAR_ENABLED,
            carId,
          ),
        );
        expect(result, enabled);
      });

      test('enableCar() calls METHOD_ENABLE_CAR of the platform channel with '
          'the carId', () async {
        when(mockMethodChannel.invokeMethod(constants.METHOD_ENABLE_CAR, carId))
            .thenAnswer((_) async => {});
        await service.enableCar(carId: carId);

        verify(
          mockMethodChannel.invokeMethod(constants.METHOD_ENABLE_CAR, carId),
        );
      });

      test('disableCar() calls METHOD_DISABLE_CAR of the platform channel with '
          'the car id', () async {
        when(
          mockMethodChannel.invokeMethod(constants.METHOD_DISABLE_CAR, carId),
        ).thenAnswer((_) async => {});
        await service.disableCar(carId: carId);

        verify(
          mockMethodChannel.invokeMethod(constants.METHOD_DISABLE_CAR, carId),
        );
      });

      test(
        'storeCalendarIdsToSync() calls METHOD_STORE_CALENDAR_IDS_TO_SYNC of '
        'the platform channel with the car id and the list of calendars ids',
        () async {
          when(
            mockMethodChannel.invokeMethod(
              constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC,
              any,
            ),
          ).thenAnswer((_) async => {});
          final calendarIds = calendars.map((e) => e.id).toList();

          await service.storeCalendarIdsToSync(calendarIds, carId: carId);

          verify(
            mockMethodChannel.invokeMethod(
              constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC,
              {
                constants.ARGUMENT_CAR_ID: carId,
                constants.ARGUMENT_CALENDARS: calendarIds,
              },
            ),
          );
          verifyNoMoreInteractions(mockMethodChannel);
        },
      );

      test('fetchCalendarIdsToSync() calls METHOD_FETCH_CALENDAR_IDS_TO_SYNC '
          'of the platform channel with the car id and returns a list of '
          'calendar ids.', () async {
        final calendarIds = calendars.map((e) => e.id).toList();
        when(
          mockMethodChannel.invokeListMethod(
            constants.METHOD_FETCH_CALENDAR_IDS_TO_SYNC,
            carId,
          ),
        ).thenAnswer((_) async => calendarIds);

        final result = await service.fetchCalendarIdsToSync(carId: carId);

        verify(
          mockMethodChannel.invokeListMethod(
            constants.METHOD_FETCH_CALENDAR_IDS_TO_SYNC,
            carId,
          ),
        );
        verifyNoMoreInteractions(mockMethodChannel);
        expect(result, calendarIds);
      });
    });
  });
}
