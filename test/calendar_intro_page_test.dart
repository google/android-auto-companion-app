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
import 'package:android_auto_companion/screens/calendar_intro_page.dart';
import 'package:android_auto_companion/screens/calendar_setup_page.dart';
import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'calendar_intro_page_test.mocks.dart';

const _calendarFeatureIntroButtonText = 'Calendars button';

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

    when(mockCalendarSyncService.hasPermissions())
        .thenAnswer((_) async => true);
    when(mockCalendarSyncService.fetchCalendars()).thenAnswer((_) async => []);
    when(mockCalendarSyncService.fetchCalendarIdsToSync(carId: car.id))
        .thenAnswer((_) async => []);
  });

  Future<void> _buildPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CalendarSyncService>(create: (_) => mockCalendarSyncService),
        ],
        child: MaterialApp(
          home: CalendarIntroPage(car: car),
          localizationsDelegates: const [
            _CalendarIntroPageStringLocalizations.delegate,
          ],
          locale: const Locale('en', 'US'),
          navigatorObservers: [mockNavigatorObserver],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Calendars feature intro page', () {
    testWidgets(
      'requests permissions and opens calendar set up page when granted.',
      (tester) async {
        when(mockCalendarSyncService.requestPermissions())
            .thenAnswer((_) async => true);
        when(mockCalendarSyncService.isCarEnabled(carId: 'carId'))
            .thenAnswer((_) async => false);

        await _buildPage(tester);
        await tester.tap(find.text(_calendarFeatureIntroButtonText));
        await tester.pumpAndSettle();

        verify(mockCalendarSyncService.requestPermissions());
        verify(mockCalendarSyncService.enableCar(carId: anyNamed('carId')));
        verify(mockNavigatorObserver.didPush(any, any));
        expect(find.byType(CalendarSetupPage), findsOneWidget);
      },
    );

    testWidgets('requests permissions and show alert dialog on denial.', (
      tester,
    ) async {
      when(mockCalendarSyncService.requestPermissions())
          .thenAnswer((_) async => false);

      await _buildPage(tester);
      await tester.tap(find.text(_calendarFeatureIntroButtonText));
      await tester.pumpAndSettle();

      verify(mockCalendarSyncService.requestPermissions());
      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _CalendarIntroPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get calendarFeatureIntroTitle => 'Calendar title';

  @override
  String get calendarFeatureIntroSubtitle => 'Calendar subtitle';

  @override
  String get calendarFeatureIntroButtonText => _calendarFeatureIntroButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_CalendarIntroPageStringLocalizations());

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
      _CalendarIntroPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
