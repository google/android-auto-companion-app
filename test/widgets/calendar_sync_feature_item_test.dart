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
import 'package:android_auto_companion/screens/calendar_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/widgets/calendar_sync_feature_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'calendar_sync_feature_item_test.mocks.dart';

const calendarsExplanationText = 'Calendars explanation';
const featureOnText = 'Feature on';
const featureItemRequiresAssociationTitleText = 'require association';

@GenerateNiceMocks([
  MockSpec<CalendarSyncService>(),
  MockSpec<NavigatorObserver>(),
])
void main() {
  group('Calendar sync feature item', () {
    final currentCar = Car('id1', 'carName1');

    late MockCalendarSyncService mockCalendarSyncService;
    late MockNavigatorObserver mockObserver;

    void mockCalendarSyncDisabled() {
      when(mockCalendarSyncService.isCarEnabled(carId: anyNamed('carId')))
          .thenAnswer((_) async => false);
    }

    void mockCalendarSyncEnabled() {
      when(mockCalendarSyncService.isCarEnabled(carId: anyNamed('carId')))
          .thenAnswer((_) async => true);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockCalendarSyncService = MockCalendarSyncService();

      mockCalendarSyncDisabled();

      when(mockCalendarSyncService.requestPermissions())
          .thenAnswer((_) async => true);
      when(mockCalendarSyncService.fetchCalendars())
          .thenAnswer((_) async => []);
      when(mockCalendarSyncService.fetchCalendarIdsToSync(carId: currentCar.id))
          .thenAnswer((_) async => []);
    });

    Future<void> buildPage(WidgetTester tester, {Car? car}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CalendarSyncService>(
              create: (_) => mockCalendarSyncService,
            ),
          ],
          child: MaterialApp(
            home: CalendarSyncFeatureItem(currentCar: car),
            localizationsDelegates: [
              CalendarSyncFeatureItemLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('is visible', (tester) async {
      await buildPage(tester, car: currentCar);
      expect(find.text(calendarsExplanationText), findsOneWidget);
    });

    testWidgets('show association-required dialog where no car is associated', (
      tester,
    ) async {
      when(mockCalendarSyncService.hasPermissions())
          .thenAnswer((_) async => false);

      await buildPage(tester, car: null);

      await tester.tap(find.text(calendarsExplanationText));
      await tester.pumpAndSettle();

      expect(
        find.text(featureItemRequiresAssociationTitleText),
        findsOneWidget,
      );
    });

    testWidgets('show intro page, when permissions not granted', (
      tester,
    ) async {
      when(mockCalendarSyncService.hasPermissions())
          .thenAnswer((_) async => false);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(calendarsExplanationText));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(CalendarIntroPage), findsOneWidget);
    });

    testWidgets('show calendar page, when permissions are granted', (
      tester,
    ) async {
      when(mockCalendarSyncService.hasPermissions())
          .thenAnswer((_) async => true);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(calendarsExplanationText));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(CalendarPage), findsOneWidget);
    });

    testWidgets('updates state to show intro page when permission is revoked', (
      tester,
    ) async {
      when(mockCalendarSyncService.hasPermissions())
          .thenAnswer((_) async => true);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(calendarsExplanationText));
      await tester.pumpAndSettle();

      when(mockCalendarSyncService.hasPermissions())
          .thenAnswer((_) async => false);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text(calendarsExplanationText));
      await tester.pumpAndSettle();

      // Now verify that click goes to the intro page.
      expect(find.byType(CalendarIntroPage), findsOneWidget);
    });

    testWidgets('correctly has feature on for all features when turned on', (
      tester,
    ) async {
      mockCalendarSyncEnabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      expect(find.text(featureOnText), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class CalendarSyncFeatureItemLocalizations extends IntlStringLocalizations {
  @override
  String get calendarsExplanation => calendarsExplanationText;

  @override
  String get featureOn => featureOnText;

  @override
  String get featureItemRequiresAssociationTitle =>
      featureItemRequiresAssociationTitleText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(CalendarSyncFeatureItemLocalizations());

  static const LocalizationsDelegate<StringLocalizations> delegate =
      TestStringLocalizationsDelegate();
}

class TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  const TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      CalendarSyncFeatureItemLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
