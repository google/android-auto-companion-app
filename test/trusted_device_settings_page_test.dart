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
import 'package:android_auto_companion/screens/trust_agent_enrollment_page.dart';
import 'package:android_auto_companion/screens/trusted_device_intro_page.dart';
import 'package:android_auto_companion/screens/trusted_device_settings_page.dart';
import 'package:android_auto_companion/screens/unlock_history_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'test_utils/util.dart';
import 'trusted_device_settings_page_test.mocks.dart';

const turnOffText = 'Turn off';
const turnOnText = 'Turn on';
const unlockHistoryEntryText = 'Recent activity';
const convenientOptionText = 'Convenient option';
const secureOptionText = 'Secure option';
const cancelButtonText = 'Cancel button text';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Trusted device settings page', () {
    final associatedCar = Car('id', 'carName');

    late TrustedDeviceStorage trustedDeviceStorage;
    late TrustedDeviceManager trustedDeviceManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() async {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();
      setUpStorageForTest();
      trustedDeviceStorage = TrustedDeviceStorage();

      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockMethodChannel);

      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => []);
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_DEVICE_UNLOCK_REQUIRED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeListMethod(
          trusted_device_constants.GET_UNLOCK_HISTORY,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => []);
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.SHOULD_SHOW_UNLOCK_NOTIFICATION,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.ENROLL_TRUST_AGENT,
          any,
        ),
      ).thenAnswer((_) async => true);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<TrustedDeviceStorage>(create: (_) => trustedDeviceStorage),
          ],
          child: MaterialApp(
            theme: ThemeData(useMaterial3: false),
            home: TrustedDeviceSettingsPage(car: associatedCar),
            localizationsDelegates: const [
              TrustedDeviceSettingsPageStringLocalizations.delegate,
            ],
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets(
      'populate turn off button label when this device has already been '
      'enrolled as trusted device',
      (tester) async {
        await buildPage(tester);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text(turnOffText), findsOneWidget);
      },
    );

    testWidgets(
      'populate turn on button label when this device has not been enrolled '
      'as trusted device',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
            carToMap(associatedCar),
          ),
        ).thenAnswer((_) async => false);
        await buildPage(tester);

        expect(find.text(turnOnText), findsOneWidget);
      },
    );

    testWidgets(
      'show recent activity entry when this device has been enrolled as '
      'trusted device',
      (tester) async {
        await buildPage(tester);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text(unlockHistoryEntryText), findsOneWidget);

        await tester.tap(find.text(unlockHistoryEntryText));

        await tester.pump();
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(UnlockHistoryPage), findsOneWidget);
      },
    );

    testWidgets(
      'navigate to trust agent introduction page when tap turn on button',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
            carToMap(associatedCar),
          ),
        ).thenAnswer((_) async => false);
        await buildPage(tester);
        await tester.pumpAndSettle();

        await tester.tap(find.text(turnOnText));

        await tester.pump();
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(TrustedDeviceIntroPage), findsOneWidget);
      },
    );

    testWidgets(
      'navigate to trust agent enrollment page when tap turn on button',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
            carToMap(associatedCar),
          ),
        ).thenAnswer((_) async => false);
        await trustedDeviceStorage.markEnrolled(associatedCar.id);

        await buildPage(tester);
        await tester.pumpAndSettle();

        await tester.tap(find.text(turnOnText));

        await tester.pump();
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(TrustAgentEnrollmentPage), findsOneWidget);
      },
    );

    testWidgets('updates button text if trust agent turned on', (tester) async {
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);

      final pageState = tester.state<TrustedDeviceSettingsState>(
        find.byType(TrustedDeviceSettingsPage),
      );
      pageState.onEnrollmentCompleted(associatedCar);
      await tester.pumpAndSettle();

      expect(find.text(turnOffText), findsOneWidget);
    });

    testWidgets('ignores trust agent complete for different car', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      final differentCar = Car('differentId', 'differetName');
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(differentCar),
        ),
      ).thenAnswer((_) async => true);

      final pageState = tester.state<TrustedDeviceSettingsState>(
        find.byType(TrustedDeviceSettingsPage),
      );
      pageState.onEnrollmentCompleted(differentCar);
      await tester.pumpAndSettle();

      expect(find.text(turnOnText), findsOneWidget);
    });

    testWidgets('updates button text if trust agent turned off', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester);
      await tester.pumpAndSettle();

      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => false);

      final pageState = tester.state<TrustedDeviceSettingsState>(
        find.byType(TrustedDeviceSettingsPage),
      );
      pageState.onUnenroll(associatedCar.id);
      await tester.pumpAndSettle();

      expect(find.text(turnOnText), findsOneWidget);
    });

    testWidgets('ignores trust agent unenroll for different car', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester);
      await tester.pumpAndSettle();

      final differentCar = Car('differentId', 'differetName');
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(differentCar),
        ),
      ).thenAnswer((_) async => false);

      final pageState = tester.state<TrustedDeviceSettingsState>(
        find.byType(TrustedDeviceSettingsPage),
      );
      pageState.onUnenroll(differentCar.id);
      await tester.pumpAndSettle();

      expect(find.text(turnOffText), findsOneWidget);
    });

    testWidgets('call setDeviceUnlockRequired with false when user clicks the '
        'convenient option', (tester) async {
      final arguments = {
        connected_device_constants.CAR_ID_KEY: associatedCar.id,
        connected_device_constants.CAR_NAME_KEY: associatedCar.name,
        trusted_device_constants.IS_DEVICE_UNLOCK_REQUIRED_KEY: false
            .toString(),
      };

      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.SET_DEVICE_UNLOCK_REQUIRED,
          arguments,
        ),
      ).thenAnswer((_) async => {});

      await buildPage(tester);
      await tester.pumpAndSettle();
      expect(find.text(convenientOptionText), findsOneWidget);

      await tester.tap(find.text(convenientOptionText));

      verify(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.SET_DEVICE_UNLOCK_REQUIRED,
          arguments,
        ),
      );
    });

    testWidgets(
      'call setDeviceUnlockRequired with true when user clicks the secure '
      'option',
      (tester) async {
        final arguments = {
          connected_device_constants.CAR_ID_KEY: associatedCar.id,
          connected_device_constants.CAR_NAME_KEY: associatedCar.name,
          trusted_device_constants.IS_DEVICE_UNLOCK_REQUIRED_KEY: true
              .toString(),
        };

        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_DEVICE_UNLOCK_REQUIRED,
            arguments,
          ),
        ).thenAnswer((_) async => {});

        await buildPage(tester);
        await tester.pumpAndSettle();
        expect(find.text(secureOptionText), findsOneWidget);

        await tester.tap(find.text(secureOptionText));

        verify(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_DEVICE_UNLOCK_REQUIRED,
            arguments,
          ),
        );
      },
    );

    testWidgets(
      'call setShowUnlockNotification with `false` when click switch button.',
      (tester) async {
        final arguments = {
          connected_device_constants.CAR_ID_KEY: associatedCar.id,
          connected_device_constants.CAR_NAME_KEY: associatedCar.name,
          trusted_device_constants.SHOULD_SHOW_UNLOCK_NOTIFICATION_KEY: false
              .toString(),
        };

        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_SHOW_UNLOCK_NOTIFICATION,
            arguments,
          ),
        ).thenAnswer((_) async => {});

        await buildPage(tester);
        await tester.pumpAndSettle();
        expect(find.byType(Switch), findsOneWidget);

        await tester.tap(find.byType(Switch));

        verify(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_SHOW_UNLOCK_NOTIFICATION,
            arguments,
          ),
        );
      },
    );

    testWidgets(
      'call setShowUnlockNotification with `true` when click switch button.',
      (tester) async {
        final arguments = {
          connected_device_constants.CAR_ID_KEY: associatedCar.id,
          connected_device_constants.CAR_NAME_KEY: associatedCar.name,
          trusted_device_constants.SHOULD_SHOW_UNLOCK_NOTIFICATION_KEY: true
              .toString(),
        };

        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_SHOW_UNLOCK_NOTIFICATION,
            arguments,
          ),
        ).thenAnswer((_) async => {});
        when(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SHOULD_SHOW_UNLOCK_NOTIFICATION,
            carToMap(associatedCar),
          ),
        ).thenAnswer((_) async => false);

        await buildPage(tester);
        await tester.pumpAndSettle();
        expect(find.byType(Switch), findsOneWidget);

        await tester.tap(find.byType(Switch));

        verify(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.SET_SHOW_UNLOCK_NOTIFICATION,
            arguments,
          ),
        );
      },
    );
  });
}

/// Test localization that loads custom strings just for testing.
class TrustedDeviceSettingsPageStringLocalizations
    extends IntlStringLocalizations {
  @override
  String get turnOff => turnOffText;

  @override
  String get turnOn => turnOnText;

  @override
  String get recentUnlockActivityTitle => unlockHistoryEntryText;

  @override
  String get quickUnlockConvenientOption => convenientOptionText;

  @override
  String get quickUnlockSecureOption => secureOptionText;

  @override
  String get cancelButtonLabel => cancelButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(TrustedDeviceSettingsPageStringLocalizations());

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
      TrustedDeviceSettingsPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
