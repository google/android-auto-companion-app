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
import 'package:android_auto_companion/screens/trusted_device_configuration_page.dart';
import 'package:android_auto_companion/screens/trusted_device_intro_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'trusted_device_intro_page_test.mocks.dart';

const continueButtonText = 'continue';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Trusted device intro page', () {
    final associatedCar = Car('id', 'carName');
    final otherCar = Car('id2', 'carName2');

    late TrustedDeviceManager trustedDeviceManager;
    late TrustedDeviceStorage trustedDeviceStorage;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();
      trustedDeviceStorage = TrustedDeviceStorage();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockMethodChannel);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<TrustedDeviceStorage>(create: (_) => trustedDeviceStorage),
          ],
          child: MaterialApp(
            home: TrustedDeviceIntroPage(associatedCar: associatedCar),
            localizationsDelegates: [
              TrustedDeviceIntroPageStringLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('clicking continue navigates to configuration page', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.tap(find.text(continueButtonText));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(TrustedDeviceConfigurationPage), findsOneWidget);
    });

    testWidgets('navigates back on enrollment completed', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      pageState.onEnrollmentCompleted(associatedCar);

      await tester.pumpAndSettle();

      verify(mockObserver.didPop(any, any));
      expect(find.byType(TrustedDeviceIntroPage), findsNothing);
    });

    testWidgets('ignores wrong car id on enrollment completed', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      pageState.onEnrollmentCompleted(otherCar);

      await tester.pumpAndSettle();

      verifyNever(mockObserver.didPop(any, any));
    });

    testWidgets('navigates back on enrollment error', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      // The actual value of the error does not matter.
      final error = EnrollmentError.unknown;
      pageState.onEnrollmentError(associatedCar, error);

      await tester.pumpAndSettle();

      verify(mockObserver.didPop(any, any));
      expect(find.byType(TrustedDeviceIntroPage), findsNothing);
    });

    testWidgets('ignores wrong car id on enrollment error', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      // The actual value of the error does not matter.
      final error = EnrollmentError.unknown;
      pageState.onEnrollmentError(otherCar, error);

      await tester.pumpAndSettle();

      verifyNever(mockObserver.didPop(any, any));
    });

    testWidgets('navigates back on unenroll', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      pageState.onUnenroll(associatedCar.id);

      await tester.pumpAndSettle();

      verify(mockObserver.didPop(any, any));
      expect(find.byType(TrustedDeviceIntroPage), findsNothing);
    });

    testWidgets('ignores wrong car id on unenroll', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<TrustedDeviceIntroPageState>(
        find.byType(TrustedDeviceIntroPage),
      );

      pageState.onUnenroll(otherCar.id);

      await tester.pumpAndSettle();

      verifyNever(mockObserver.didPop(any, any));
    });
  });
}

class TrustedDeviceIntroPageStringLocalizations
    extends IntlStringLocalizations {
  @override
  String get continueButtonLabel => continueButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(TrustedDeviceIntroPageStringLocalizations());

  static final LocalizationsDelegate<StringLocalizations> delegate =
      TestStringLocalizationsDelegate();
}

class TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      TrustedDeviceIntroPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
