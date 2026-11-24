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

import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/screens/calendar_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/calendar_sync_constants.dart'
    as constants;
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:android_auto_companion/calendar_view_data.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'calendar_page_test.mocks.dart';

// Mock strings for testing.
const _noCalendarFoundText = 'No Calendars';
const _turnOffText = 'Turn Off';
const _turnOnText = 'Turn On';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  final car = Car('carId', 'carName');

  final calendars = [
    CalendarViewData('id1', 'calendar 1', Colors.red[500], 'account1'),
    CalendarViewData('id2', 'calendar 2', Colors.blue[500], 'account2'),
  ];

  late CalendarSyncService calendarSyncService;

  late MockNavigatorObserver mockNavigatorObserver;
  late MockMethodChannel mockMethodChannel;

  setUp(() {
    mockNavigatorObserver = MockNavigatorObserver();
    mockMethodChannel = MockMethodChannel();
    calendarSyncService = CalendarSyncService(methodChannel: mockMethodChannel);

    when(mockMethodChannel.invokeMethod(constants.METHOD_HAS_PERMISSIONS))
        .thenAnswer((_) async => true);
    when(mockMethodChannel.invokeMethod(constants.METHOD_REQUEST_PERMISSIONS))
        .thenAnswer((_) async => true);
    when(mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS))
        .thenAnswer(
          (_) async =>
              json.encode(calendars.map((cal) => cal.toJson()).toList()),
        );
    when(mockMethodChannel.invokeMethod(constants.METHOD_IS_CAR_ENABLED, any))
        .thenAnswer((_) async => true);
    when(mockMethodChannel.invokeMethod(constants.METHOD_ENABLE_CAR, any))
        .thenAnswer((_) async => null);
    when(mockMethodChannel.invokeMethod(constants.METHOD_DISABLE_CAR, any))
        .thenAnswer((_) async => null);
    when(
      mockMethodChannel.invokeListMethod(
        constants.METHOD_FETCH_CALENDAR_IDS_TO_SYNC,
        any,
      ),
    ).thenAnswer((_) async => <String>[]);
    when(
      mockMethodChannel.invokeMethod(
        constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC,
        any,
      ),
    ).thenAnswer((_) async => null);
  });

  Future<void> _buildPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CalendarSyncService>(create: (_) => calendarSyncService),
        ],
        child: MaterialApp(
          home: CalendarPage(car: car),
          localizationsDelegates: const [
            _CalendarPageStringLocalizations.delegate,
          ],
          locale: const Locale('en', 'US'),
          navigatorObservers: [mockNavigatorObserver],
        ),
      ),
    );
  }

  group('Calendar page tests', () {
    testWidgets('Disable sync calls platform', (tester) async {
      await _buildPage(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_turnOffText));

      verify(
        mockMethodChannel.invokeMethod(constants.METHOD_DISABLE_CAR, car.id),
      );
    });

    testWidgets('Re-enable sync', (tester) async {
      await _buildPage(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_turnOffText));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_turnOnText));

      verify(
        mockMethodChannel.invokeMethod(constants.METHOD_ENABLE_CAR, car.id),
      );
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _CalendarPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get noCalendarsFound => _noCalendarFoundText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_CalendarPageStringLocalizations());

  static const LocalizationsDelegate<StringLocalizations> delegate =
      _TestStringLocalizationsDelegate();
}

class _TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  const _TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      _CalendarPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
