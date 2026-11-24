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

import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/screens/calendar_setup_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:android_auto_companion/calendar_view_data.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'calendar_setup_page_test.mocks.dart';

const _calendarFeatureSetupButtonText = 'Continue';

@GenerateNiceMocks([
  MockSpec<CalendarSyncService>(),
  MockSpec<NavigatorObserver>(),
])
void main() {
  final car = Car('carId', 'carName');

  late MockCalendarSyncService mockCalendarSyncService;
  late MockNavigatorObserver mockNavigatorObserver;

  setUp(() {
    mockNavigatorObserver = MockNavigatorObserver();
    mockCalendarSyncService = MockCalendarSyncService();
    final testNumber = 100;
    final calendars = [
      for (var i = 1; i <= testNumber; i++)
        CalendarViewData(i.toString(), 'title', null, i.toString()),
    ];
    final calendarIds = [for (var i = 1; i <= testNumber; i++) i.toString()];
    when(mockCalendarSyncService.fetchCalendars())
        .thenAnswer((_) async => calendars);
    when(mockCalendarSyncService.fetchCalendarIdsToSync(carId: car.id))
        .thenAnswer((_) async => calendarIds);
    when(mockCalendarSyncService.hasPermissions())
        .thenAnswer((_) async => true);
  });

  Future<void> _buildPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CalendarSyncService>(create: (_) => mockCalendarSyncService),
        ],
        child: MaterialApp(
          home: CalendarSetupPage(car: car),
          localizationsDelegates: const [
            _CalendarSetupPageStringLocalizations.delegate,
          ],
          locale: const Locale('en', 'US'),
          navigatorObservers: [mockNavigatorObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Calendars feature setup page', () {
    testWidgets(
      'pressing continue button navigates to car details page and shows '
      'snackbar',
      (tester) async {
        when(mockCalendarSyncService.requestPermissions())
            .thenAnswer((_) async => true);
        when(mockCalendarSyncService.isCarEnabled(carId: 'carId'))
            .thenAnswer((_) async => true);

        await _buildPage(tester);
        await tester.tap(find.text(_calendarFeatureSetupButtonText));
        await tester.pump();
        expect(find.byType(SnackBar), findsOneWidget);

        await tester.pumpAndSettle();

        verify(mockNavigatorObserver.didPop(any, any));
      },
    );
  });
}

/// Test localization that loads custom strings just for testing.
class _CalendarSetupPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get calendarSetupTitle => 'Calendar title';

  @override
  String get calendarSetupDescription => 'Calendar subtitle';

  @override
  String get continueButtonLabel => _calendarFeatureSetupButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_CalendarSetupPageStringLocalizations());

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
      _CalendarSetupPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
