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
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/widgets/calendar_item.dart';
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

import 'calendar_item_test.mocks.dart';

// Mock strings for testing.
const _noCalendarFoundText = 'There are no calendars available on your device.';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  final car = Car('carId', 'carName');

  final calendars = [
    CalendarViewData('id1', 'calendar 1', Colors.red[500], 'account1'),
    CalendarViewData('id2', 'calendar 2', Colors.blue[500], 'account2'),
  ];

  late CalendarSyncService calendarSyncService;
  late MockMethodChannel mockMethodChannel;

  setUp(() {
    mockMethodChannel = MockMethodChannel();
    calendarSyncService = CalendarSyncService(methodChannel: mockMethodChannel);

    when(mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS))
        .thenAnswer(
          (_) async =>
              json.encode(calendars.map((cal) => cal.toJson()).toList()),
        );
    when(mockMethodChannel.invokeMethod(constants.METHOD_IS_CAR_ENABLED, any))
        .thenAnswer((_) async => true);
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

  Future<CalendarItem> _buildCalendarItem(WidgetTester tester) async {
    final calendarItem = CalendarItem(car: car);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CalendarSyncService>(create: (_) => calendarSyncService),
        ],
        child: MaterialApp(
          home: Scaffold(body: calendarItem),
          localizationsDelegates: [CalendarItemStringLocalizations.delegate],
          locale: Locale('en', 'US'),
        ),
      ),
    );
    return calendarItem;
  }

  group('Calendar item tests', () {
    testWidgets('No calendars to display', (tester) async {
      when(mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS))
          .thenAnswer((_) async => json.encode(<String>[]));

      await _buildCalendarItem(tester);
      await tester.pumpAndSettle();

      expect(find.text(_noCalendarFoundText), findsOneWidget);
    });

    testWidgets('Populates list with calendars', (tester) async {
      await _buildCalendarItem(tester);
      await tester.pumpAndSettle();

      for (final calendar in calendars) {
        final titleTextFinder = find.text(calendar.title);
        expect(titleTextFinder, findsOneWidget);
        expect(find.text(calendar.account!), findsOneWidget);

        final switchTileFinder = find.ancestor(
          of: titleTextFinder.first,
          matching: find.byType(SwitchListTile),
        );
        final switchTile = tester.widget(switchTileFinder) as SwitchListTile;
        final indicatorPadding = switchTile.secondary as Padding;
        final indicator = indicatorPadding.child as Container;
        final decoration = indicator.decoration as BoxDecoration;

        expect(decoration.color, equals(calendar.color));
      }
    });

    testWidgets('Select calendar', (tester) async {
      await _buildCalendarItem(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(calendars[1].title));

      verify(
        mockMethodChannel.invokeMethod(
          constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC,
          {
            constants.ARGUMENT_CALENDARS: {'id2'},
            constants.ARGUMENT_CAR_ID: car.id,
          },
        ),
      );
    });

    testWidgets('Select multiple calendars', (tester) async {
      await _buildCalendarItem(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(calendars[0].title));
      await tester.tap(find.text(calendars[1].title));

      verify(
        mockMethodChannel.invokeMethod(
          constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC,
          argThat(
            allOf(
              containsPair(constants.ARGUMENT_CAR_ID, car.id),
              containsPair(constants.ARGUMENT_CALENDARS, {'id1', 'id2'}),
            ),
          ),
        ),
      );
    });

    testWidgets('Calendars are alphabetically sorted for an account', (
      tester,
    ) async {
      final sortedCalendars = [
        'calendar A',
        'calendar B',
        'calendar C',
        'calendar D',
      ];
      final calendars = [
        CalendarViewData('id1', sortedCalendars[3], Colors.red[500], 'account'),
        CalendarViewData('id2', sortedCalendars[1], Colors.red[500], 'account'),
        CalendarViewData('id4', sortedCalendars[0], Colors.red[500], 'account'),
        CalendarViewData('id5', sortedCalendars[2], Colors.red[500], 'account'),
      ];

      when(mockMethodChannel.invokeMethod(constants.METHOD_RETRIEVE_CALENDARS))
          .thenAnswer(
            (_) async =>
                json.encode(calendars.map((cal) => cal.toJson()).toList()),
          );

      await _buildCalendarItem(tester);
      await tester.pumpAndSettle();

      final switchListTileFinder = find.byType(SwitchListTile);
      expect(switchListTileFinder, findsNWidgets(4));

      for (var index = 0; index < calendars.length; index++) {
        final switchListTile =
            tester.widget(switchListTileFinder.at(index)) as SwitchListTile;
        final titleTextTransformed = switchListTile.title as Transform;
        final titleText = titleTextTransformed.child as Text;
        expect(titleText.data, sortedCalendars[index]);
      }
    });
  });
}

/// Test localization that loads custom strings just for testing.
class CalendarItemStringLocalizations extends IntlStringLocalizations {
  @override
  String get noCalendarsFound => _noCalendarFoundText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(CalendarItemStringLocalizations());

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
      CalendarItemStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
