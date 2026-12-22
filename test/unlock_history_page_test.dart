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
import 'package:android_auto_companion/screens/unlock_history_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:intl/intl.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'test_utils/util.dart';
import 'unlock_history_page_test.mocks.dart';

const todayText = 'Today Text';
const yesterdayText = 'Yesterday Text';
const daysAgoLabel = 'Days ago label';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  final dateFormatter = DateFormat.yMMMd();
  final timeFormatter = DateFormat.jm();
  final associatedCar = Car('id', 'carName');
  final now = DateTime(2019, 11, 2, 21, 19);
  final earlierToday = now.subtract(Duration(hours: 1));
  final oneDayAgo = now.subtract(Duration(days: 1));
  final twoDaysAgo = now.subtract(Duration(days: 2));

  group('Unlock history page tests', () {
    late TrustedDeviceManager trustedDeviceManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockMethodChannel);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        Provider<TrustedDeviceManager>(
          create: (_) => trustedDeviceManager,
          child: MaterialApp(
            home: UnlockHistoryPage(car: associatedCar),
            localizationsDelegates: const [
              UnlockHistoryPageLocalizations.delegate,
            ],
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('Populates unlock history for today group', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => [now.toIso8601String()]);

      await withClock(Clock.fixed(now), () async {
        await buildPage(tester);

        await tester.pumpAndSettle();
      });

      expect(find.text(todayText.toUpperCase()), findsOneWidget);
      expect(
        find.text(dateFormatter.format(now).toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(timeFormatter.format(now)), findsOneWidget);
    });

    testWidgets('Populates unlock history for yesterday group', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => [oneDayAgo.toIso8601String()]);

      await withClock(Clock.fixed(now), () async {
        await buildPage(tester);

        await tester.pumpAndSettle();
      });

      expect(find.text(yesterdayText.toUpperCase()), findsOneWidget);
      expect(
        find.text(dateFormatter.format(oneDayAgo).toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(timeFormatter.format(oneDayAgo)), findsOneWidget);
    });

    testWidgets('Populates unlock history for 2 days ago group', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => [twoDaysAgo.toIso8601String()]);

      await withClock(Clock.fixed(now), () async {
        await buildPage(tester);

        await tester.pumpAndSettle();
      });

      expect(find.text('2 $daysAgoLabel'.toUpperCase()), findsOneWidget);
      expect(
        find.text(dateFormatter.format(twoDaysAgo).toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(timeFormatter.format(twoDaysAgo)), findsOneWidget);
    });

    testWidgets('Populates multiple date groups', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer(
        (_) async => [oneDayAgo.toIso8601String(), now.toIso8601String()],
      );

      await withClock(Clock.fixed(now), () async {
        await buildPage(tester);

        await tester.pumpAndSettle();
      });

      expect(find.text(todayText.toUpperCase()), findsOneWidget);
      expect(find.text(yesterdayText.toUpperCase()), findsOneWidget);
    });

    testWidgets('Populates multiples times for the same date', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer(
        (_) async => [earlierToday.toIso8601String(), now.toIso8601String()],
      );

      await withClock(Clock.fixed(now), () async {
        await buildPage(tester);

        await tester.pumpAndSettle();
      });

      expect(find.text(timeFormatter.format(earlierToday)), findsOneWidget);
      expect(find.text(timeFormatter.format(now)), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class UnlockHistoryPageLocalizations extends IntlStringLocalizations {
  @override
  String get today => todayText;

  @override
  String get yesterday => yesterdayText;

  @override
  String get daysAgo => daysAgoLabel;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(UnlockHistoryPageLocalizations());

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
      UnlockHistoryPageLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
