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

import 'package:android_auto_companion/application_storage.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/screens/trust_agent_enrollment_page.dart';
import 'package:android_auto_companion/screens/trusted_device_intro_page.dart';
import 'package:android_auto_companion/screens/trusted_device_settings_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:android_auto_companion/widgets/trusted_device_feature_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../test_utils/util.dart';
import 'trusted_device_feature_item_test.mocks.dart';

const shortUnlockExplanationText = 'Unlock explanation';
const trustedDeviceExplanation = 'Trusted device explanation';
const featureOnText = 'Feature on';
const featureItemRequiresAssociationTitleText = 'require association';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Trusted device feature item', () {
    final currentCar = Car('id1', 'carName1');
    final otherAssociatedCar = Car('id2', 'carName2');
    final associatedCars = [currentCar, otherAssociatedCar];

    late TrustedDeviceManager trustedDeviceManager;

    late MockMethodChannel mockMethodChannel;
    late MockMethodChannel mockTrustedDeviceMethodChannel;
    late ApplicationStorage appStorage;
    late TrustedDeviceStorage trustedDeviceStorage;
    late MockNavigatorObserver mockObserver;

    void mockTrustedDeviceDisabled() {
      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          any,
        ),
      ).thenAnswer((_) async => false);
    }

    void mockTrustedDeviceEnabled() {
      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          any,
        ),
      ).thenAnswer((_) async => true);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      setUpStorageForTest();
      appStorage = ApplicationStorage();
      trustedDeviceStorage = TrustedDeviceStorage();

      mockTrustedDeviceMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockTrustedDeviceMethodChannel);

      mockTrustedDeviceDisabled();

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.ENROLL_TRUST_AGENT,
          any,
        ),
      ).thenAnswer((_) async => true);

      for (final car in associatedCars) {
        when(
          mockTrustedDeviceMethodChannel.invokeMethod(
            trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
            carToMap(car),
          ),
        ).thenAnswer((_) async => true);
        when(
          mockTrustedDeviceMethodChannel.invokeMethod(
            trusted_device_constants.IS_DEVICE_UNLOCK_REQUIRED,
            carToMap(car),
          ),
        ).thenAnswer((_) async => true);
        when(
          mockTrustedDeviceMethodChannel.invokeListMethod(
            trusted_device_constants.GET_UNLOCK_HISTORY,
            carToMap(car),
          ),
        ).thenAnswer((_) async => []);
        when(
          mockTrustedDeviceMethodChannel.invokeMethod(
            trusted_device_constants.SHOULD_SHOW_UNLOCK_NOTIFICATION,
            carToMap(car),
          ),
        ).thenAnswer((_) async => true);
      }
    });

    Future<void> buildPage(WidgetTester tester, {Car? car}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<ApplicationStorage>(create: (_) => appStorage),
            Provider<TrustedDeviceStorage>(create: (_) => trustedDeviceStorage),
          ],
          child: MaterialApp(
            home: TrustedDeviceFeatureItem(currentCar: car),
            localizationsDelegates: [
              TrustedDeviceFeatureAItemLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('show association-required dialog where no car is associated', (
      tester,
    ) async {
      await buildPage(tester, car: null);

      await tester.tap(find.text(shortUnlockExplanationText));
      await tester.pumpAndSettle();

      expect(
        find.text(featureItemRequiresAssociationTitleText),
        findsOneWidget,
      );
    });

    testWidgets(
      'navigates to trusted device settings page if click trusted device'
      ' feature',
      (tester) async {
        await buildPage(tester, car: currentCar);
        await tester.tap(find.text(shortUnlockExplanationText));

        await tester.pump();
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(TrustedDeviceSettingsPage), findsOneWidget);
      },
    );

    testWidgets('correctly has feature on when trusted device enabled', (
      tester,
    ) async {
      mockTrustedDeviceEnabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      expect(find.text(featureOnText), findsOneWidget);
    });

    testWidgets('correctly updates the trust agent feature to on', (
      tester,
    ) async {
      mockTrustedDeviceDisabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(currentCar),
        ),
      ).thenAnswer((_) async => true);

      final pageState = tester.state<TrustedDeviceFeatureItemState>(
        find.byType(TrustedDeviceFeatureItem),
      );
      pageState.onEnrollmentCompleted(currentCar);

      await tester.pumpAndSettle();

      expect(find.text(featureOnText), findsOneWidget);
    });

    testWidgets('ignores trust agent enabled for non-current car', (
      tester,
    ) async {
      mockTrustedDeviceDisabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(otherAssociatedCar),
        ),
      ).thenAnswer((_) async => true);

      final pageState = tester.state<TrustedDeviceFeatureItemState>(
        find.byType(TrustedDeviceFeatureItem),
      );
      pageState.onEnrollmentCompleted(otherAssociatedCar);

      await tester.pumpAndSettle();

      expect(find.text(featureOnText), findsNothing);
    });

    testWidgets('correctly updates the trust agent feature to off', (
      tester,
    ) async {
      mockTrustedDeviceEnabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(currentCar),
        ),
      ).thenAnswer((_) async => false);

      final pageState = tester.state<TrustedDeviceFeatureItemState>(
        find.byType(TrustedDeviceFeatureItem),
      );
      pageState.onUnenroll(currentCar.id);

      await tester.pumpAndSettle();

      expect(find.text(trustedDeviceExplanation), findsOneWidget);
    });

    testWidgets('ignores trust agent unenrolled for non-current car', (
      tester,
    ) async {
      mockTrustedDeviceEnabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(otherAssociatedCar),
        ),
      ).thenAnswer((_) async => false);

      final pageState = tester.state<TrustedDeviceFeatureItemState>(
        find.byType(TrustedDeviceFeatureItem),
      );
      pageState.onUnenroll(otherAssociatedCar.id);

      await tester.pumpAndSettle();

      expect(find.text(trustedDeviceExplanation), findsNothing);
    });

    testWidgets(
      'navigates to trusted device intro page if feature not enabled',
      (tester) async {
        mockTrustedDeviceDisabled();

        await buildPage(tester, car: currentCar);
        await tester.pumpAndSettle();

        await tester.tap(find.text(shortUnlockExplanationText));
        await tester.pumpAndSettle();

        expect(find.byType(TrustedDeviceIntroPage), findsOneWidget);
      },
    );

    testWidgets(
      'navigates to enrollment page if trusted device previously enrolled',
      (tester) async {
        mockTrustedDeviceDisabled();
        await trustedDeviceStorage.markEnrolled(currentCar.id);

        await buildPage(tester, car: currentCar);
        await tester.pumpAndSettle();

        await tester.tap(find.text(shortUnlockExplanationText));
        await tester.pumpAndSettle();

        expect(find.byType(TrustAgentEnrollmentPage), findsOneWidget);
      },
    );

    testWidgets(
      'navigates to trusted device settings page if feature enabled',
      (tester) async {
        mockTrustedDeviceDisabled();

        await buildPage(tester, car: currentCar);
        await tester.pumpAndSettle();

        when(
          mockTrustedDeviceMethodChannel.invokeMethod(
            trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
            carToMap(currentCar),
          ),
        ).thenAnswer((_) async => true);

        final pageState = tester.state<TrustedDeviceFeatureItemState>(
          find.byType(TrustedDeviceFeatureItem),
        );
        pageState.onEnrollmentCompleted(currentCar);

        await tester.pumpAndSettle();

        await tester.tap(find.text(shortUnlockExplanationText));
        await tester.pumpAndSettle();

        expect(find.byType(TrustedDeviceSettingsPage), findsOneWidget);
      },
    );
  });
}

/// Test localization that loads custom strings just for testing.
class TrustedDeviceFeatureAItemLocalizations extends IntlStringLocalizations {
  @override
  String get shortUnlockExplanation => shortUnlockExplanationText;

  @override
  String get featureOn => featureOnText;

  @override
  String get trustedDeviceFeatureExplanation => trustedDeviceExplanation;

  @override
  String get featureItemRequiresAssociationTitle =>
      featureItemRequiresAssociationTitleText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(TrustedDeviceFeatureAItemLocalizations());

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
      TrustedDeviceFeatureAItemLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
