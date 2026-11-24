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
import 'package:android_auto_companion/screens/trust_agent_error_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'test_utils/util.dart';
import 'trust_agent_enrollment_page_test.mocks.dart';

const okButtonText = 'ok';
const cancelButtonText = 'Cancel button text';
const enrollingLoadingText = 'loading';
const retryButtonText = 'retry';

const resendTitle = 'reseend title';
const resendBody = 'resend body';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Trust Agent Enrollment page', () {
    late TrustedDeviceManager trustedDeviceManager;
    late TrustedDeviceStorage trustedDeviceStorage;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockMethodChannel);
      setUpStorageForTest();
      trustedDeviceStorage = TrustedDeviceStorage();
      mockObserver = MockNavigatorObserver();

      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.ENROLL_TRUST_AGENT,
          any,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.STOP_TRUST_AGENT_ENROLLMENT,
          any,
        ),
      ).thenAnswer((_) async => true);
    });

    Future<void> buildPage(WidgetTester tester, Car associatedCar) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<TrustedDeviceStorage>(create: (_) => trustedDeviceStorage),
          ],
          child: MaterialApp(
            home: TrustAgentEnrollmentPage(associatedCar: associatedCar),
            localizationsDelegates: [
              TrustAgentEnrollmentPageLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets(
      'navigates back when enrollment has been confirmed and shows snackbar',
      (tester) async {
        final associatedCar = Car('id', 'name');
        await buildPage(tester, associatedCar);

        final pageState = tester.state<TrustAgentEnrollmentState>(
          find.byType(TrustAgentEnrollmentPage),
        );
        pageState.onEnrollmentCompleted(associatedCar);

        await tester.pump();
        expect(find.byType(SnackBar), findsOneWidget);

        await tester.pumpAndSettle();
        verify(mockObserver.didPop(any, any));
      },
    );

    testWidgets(
      'store enrollment status to storage when enrollment has been completed',
      (tester) async {
        final associatedCar = Car('id', 'name');
        await buildPage(tester, associatedCar);

        final pageState = tester.state<TrustAgentEnrollmentState>(
          find.byType(TrustAgentEnrollmentPage),
        );
        pageState.onEnrollmentCompleted(associatedCar);

        // Allow the update to be written to the storage.
        await tester.pumpAndSettle();

        expect(
          await trustedDeviceStorage.isFirstTimeEnrollment(associatedCar.id),
          isFalse,
        );
      },
    );

    testWidgets('navigates back if unenrolled', (tester) async {
      final associatedCar = Car('id', 'name');
      await buildPage(tester, associatedCar);

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onUnenroll(associatedCar.id);

      await tester.pump();
      await tester.pumpAndSettle();

      verify(mockObserver.didPop(any, any));
    });

    testWidgets('ignores enrollment complete for different car', (
      tester,
    ) async {
      await buildPage(tester, Car('id', 'name'));

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentCompleted(Car('otherId', 'otherName'));

      await tester.pump();
      await tester.pumpAndSettle();

      verifyNever(mockObserver.didPop(any, any));
    });

    testWidgets('stops enrollment if back button pressed', (tester) async {
      final carId = 'id';
      final associatedCar = Car(carId, 'name');

      await buildPage(tester, associatedCar);

      await tester.tap(find.byType(BackButton));
      await tester.pump();

      verify(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.STOP_TRUST_AGENT_ENROLLMENT,
          carToMap(associatedCar),
        ),
      );
    });

    testWidgets(
      'displays warning dialog if phone user has not set a passcode',
      (tester) async {
        final associatedCar = Car('id', 'name');
        await buildPage(tester, associatedCar);

        final pageState = tester.state<TrustAgentEnrollmentState>(
          find.byType(TrustAgentEnrollmentPage),
        );
        pageState.onEnrollmentError(
          associatedCar,
          EnrollmentError.passcodeNotSet,
        );

        await tester.pump();

        expect(find.byType(AlertDialog), findsOneWidget);
      },
    );

    testWidgets('stops enrollment if user dismisses passcode warning dialog', (
      tester,
    ) async {
      final associatedCar = Car('id', 'name');
      await buildPage(tester, associatedCar);

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentError(
        associatedCar,
        EnrollmentError.passcodeNotSet,
      );

      // Wait for the dialog to appear. Dialog appearance tested by the previous
      // test.
      await tester.pump();

      await tester.tap(find.text(cancelButtonText));
      await tester.pump();

      verify(
        mockMethodChannel.invokeMethod(
          trusted_device_constants.STOP_TRUST_AGENT_ENROLLMENT,
          carToMap(associatedCar),
        ),
      );
    });

    testWidgets('navigates back if user dismisses passcode warning dialog', (
      tester,
    ) async {
      final associatedCar = Car('id', 'name');
      await buildPage(tester, associatedCar);

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentError(
        associatedCar,
        EnrollmentError.passcodeNotSet,
      );

      // Wait for the dialog to appear. Dialog appearance tested by the previous
      // test.
      await tester.pump();

      await tester.tap(find.text(cancelButtonText));
      await tester.pump();

      verify(mockObserver.didPop(any, any));
    });

    testWidgets('displays warning dialog if car not connected', (tester) async {
      final associatedCar = Car('id', 'name');
      await buildPage(tester, associatedCar);

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentError(
        associatedCar,
        EnrollmentError.carNotConnected,
      );

      await tester.pump();

      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets(
      'stops enrollment if user dismisses car not connected warning dialog',
      (tester) async {
        final associatedCar = Car('id', 'name');
        await buildPage(tester, associatedCar);

        final pageState = tester.state<TrustAgentEnrollmentState>(
          find.byType(TrustAgentEnrollmentPage),
        );
        pageState.onEnrollmentError(
          associatedCar,
          EnrollmentError.carNotConnected,
        );

        // Wait for the dialog to appear. Dialog appearance tested by the previous
        // test.
        await tester.pump();

        await tester.tap(find.text(okButtonText));
        await tester.pump();

        verify(
          mockMethodChannel.invokeMethod(
            trusted_device_constants.STOP_TRUST_AGENT_ENROLLMENT,
            carToMap(associatedCar),
          ),
        );
      },
    );

    testWidgets(
      'navigates back if user dismisses car not connected warning dialog',
      (tester) async {
        final associatedCar = Car('id', 'name');
        await buildPage(tester, associatedCar);

        final pageState = tester.state<TrustAgentEnrollmentState>(
          find.byType(TrustAgentEnrollmentPage),
        );
        pageState.onEnrollmentError(
          associatedCar,
          EnrollmentError.carNotConnected,
        );

        // Wait for the dialog to appear. Dialog appearance tested by the previous
        // test.
        await tester.pump();

        await tester.tap(find.text(okButtonText));
        await tester.pump();

        verify(mockObserver.didPop(any, any));
      },
    );

    testWidgets('navigates to enrollment error page if error encountered', (
      tester,
    ) async {
      final associatedCar = Car('id', 'name');
      await buildPage(tester, associatedCar);

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentError(associatedCar, EnrollmentError.unknown);

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(TrustAgentErrorPage), findsOneWidget);
    });

    testWidgets('ignores enrollment error for different car', (tester) async {
      await buildPage(tester, Car('id', 'name'));

      final pageState = tester.state<TrustAgentEnrollmentState>(
        find.byType(TrustAgentEnrollmentPage),
      );
      pageState.onEnrollmentError(
        Car('otherId', 'otherName'),
        EnrollmentError.unknown,
      );

      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(TrustAgentErrorPage), findsNothing);
    });

    testWidgets('shows retry button after timer elapsed', (tester) async {
      await buildPage(tester, Car('id', 'name'));

      expect(find.text(enrollingLoadingText), findsOneWidget);
      expect(find.text(retryButtonText), findsNothing);

      // Simulate the passage of time before the retry timer goes off.
      await tester.pump(waitingForResponseTimeout);
      await tester.pumpAndSettle();

      expect(find.text(enrollingLoadingText), findsNothing);
      expect(find.text(retryButtonText), findsOneWidget);
    });

    testWidgets('updates text after retry button clicked', (tester) async {
      await buildPage(tester, Car('id', 'name'));

      // Simulate the passage of time before the retry timer goes off.
      await tester.pump(waitingForResponseTimeout);
      await tester.pumpAndSettle();

      await tester.tap(find.text(retryButtonText));
      await tester.pumpAndSettle();

      expect(find.text(enrollingLoadingText), findsOneWidget);
      expect(find.text(resendTitle), findsOneWidget);
      expect(find.text(resendBody), findsOneWidget);
    });

    testWidgets('reshows retry button after second timer goes off', (
      tester,
    ) async {
      await buildPage(tester, Car('id', 'name'));

      // Simulate the passage of time before the retry timer goes off.
      await tester.pump(waitingForResponseTimeout);
      await tester.pumpAndSettle();

      await tester.tap(find.text(retryButtonText));
      await tester.pumpAndSettle();

      // Now a second timeout occurs.
      await tester.pump(waitingForResponseTimeout);
      await tester.pumpAndSettle();

      expect(find.text(retryButtonText), findsOneWidget);
      expect(find.text(resendTitle), findsOneWidget);
      expect(find.text(resendBody), findsOneWidget);
    });
  });
}

/// Localization that loads custom strings.
class TrustAgentEnrollmentPageLocalizations extends IntlStringLocalizations {
  @override
  String get cancelButtonLabel => cancelButtonText;

  @override
  String get enrollingLoadingLabel => enrollingLoadingText;

  @override
  String get resendEnrollmentButtonLabel => retryButtonText;

  @override
  String get resendEnrollmentTitle => resendTitle;

  @override
  String get resendEnrollmentBody => resendBody;

  @override
  String get alertDialogOkButton => okButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(TrustAgentEnrollmentPageLocalizations());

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
      TrustAgentEnrollmentPageLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
