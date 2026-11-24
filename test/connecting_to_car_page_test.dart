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
import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/logging_manager.dart';
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/models/association_data.dart';
import 'package:android_auto_companion/screens/association_error_page.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/screens/car_details_page.dart';
import 'package:android_auto_companion/screens/connecting_to_car_page.dart';
import 'package:android_auto_companion/screens/pairing_code_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:android_auto_companion/values/logging_constants.dart'
    as logging_constants;
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'connecting_to_car_page_test.mocks.dart';
import 'test_utils/util.dart';

const associatingCarId = 'carid';
const doneButtonText = 'Done button text';
const cancelButtonText = 'Cancel button text';
const connectionRetryExplanationText = 'retry explanation';
const connectionRetryButtonText = 'retry button';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Connecting to car page', () {
    final associatedCar = Car('id', 'name');

    late ConnectionManager connectionManager;
    late TrustedDeviceManager trustedDeviceManager;
    late LoggingManager loggingManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();
      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      final mockTrustedDeviceMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockTrustedDeviceMethodChannel);

      final mockLoggingMethodChannel = MockMethodChannel();
      loggingManager = LoggingManager()
        ..setMockMethodChannel(mockLoggingMethodChannel);

      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_ASSOCIATED_CARS,
        ),
      ).thenAnswer((_) async => <Map<String, String>>[]);
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_SETUP_PROFILE,
          any,
        ),
      ).thenAnswer((_) async => false);
      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          carToMap(associatedCar),
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockLoggingMethodChannel.invokeMethod(
          logging_constants.IS_LOG_SHARING_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_MANAGED_PROFILE,
        ),
      ).thenAnswer((_) async => false);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_QR_CODE_SUPPORTED,
        ),
      ).thenAnswer((_) async => false);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      ).thenAnswer((_) async => true);
    });

    setUpStorageForTest();

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
            Provider<LoggingManager>(create: (_) => loggingManager),
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<CalendarSyncService>(create: (_) => CalendarSyncService()),
            Provider<MessagingMethodChannelHandler>(
              create: (_) => MessagingMethodChannelHandler(),
            ),
            Provider<TrustedDeviceStorage>(
              create: (_) => TrustedDeviceStorage(),
            ),
            Provider<ApplicationStorage>(create: (_) => ApplicationStorage()),
          ],
          child: MaterialApp(
            home: ConnectingPage(),
            localizationsDelegates: const [
              ConnectingToCarPageLocalizations.delegate,
            ],
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets(
      'navigates to pairing code page when pairing code is available',
      (tester) async {
        await buildPage(tester);
        // Now pairing code is available.
        final pageState = tester.state<ConnectingState>(
          find.byType(ConnectingPage),
        );
        pageState.onAssociationDataChanged(
          AssociationData(
            state: AssociationState.pinConfirmation,
            pairingCode: '1234',
          ),
        );

        // Waiting for next page to pop up.
        await tester.pump();
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(PairingCodePage), findsOneWidget);
      },
    );

    testWidgets('Navigate to car details page when association complete', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<ConnectingState>(
        find.byType(ConnectingPage),
      );
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.associated, car: associatedCar),
      );

      // Waiting for next page to pop up.
      await tester.pump();
      await tester.pump();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(CarDetailsPage), findsOneWidget);
    });

    testWidgets('clears association if back button pressed', (tester) async {
      await buildPage(tester);

      // Click on the cancel button.
      await tester.tap(find.byType(BackButton));
      await tester.pump();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      );
    });

    testWidgets('displays error page if disconnected during association', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<ConnectingState>(
        find.byType(ConnectingPage),
      );
      pageState.onCarConnectionStatusChange(
        associatingCarId,
        CarConnectionStatus.disconnected,
      );

      await tester.pumpAndSettle();

      expect(find.byType(AssociationErrorPage), findsOneWidget);
    });

    testWidgets('displays error page if error during association', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<ConnectingState>(
        find.byType(ConnectingPage),
      );
      pageState.onAssociationDataChanged(
        AssociationData(
          state: AssociationState.error,
          error: AssociationError.unknown,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AssociationErrorPage), findsOneWidget);
    });

    testWidgets('navigates to Bluetooth warning page if Blutooth turned off', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<ConnectingState>(
        find.byType(ConnectingPage),
      );
      pageState.onBluetoothStateChanged(BluetoothState.off);

      await tester.pumpAndSettle();

      expect(find.byType(BluetoothWarningPage), findsOneWidget);
    });

    testWidgets('display try again text after timer goes off', (tester) async {
      await buildPage(tester);

      expect(find.text(connectionRetryExplanationText), findsNothing);
      expect(find.text(connectionRetryButtonText), findsNothing);

      // Simulate the passage of time before the retry timer goes off.
      await tester.pump(connectionTimeout);

      // The progress bar prevents a `pumpAndSettle` from completing; so we
      // wait one more second for everything to settle.
      await tester.pump(Duration(seconds: 1));

      expect(find.text(connectionRetryExplanationText), findsOneWidget);
      expect(find.text(connectionRetryButtonText), findsOneWidget);
    });

    testWidgets('clicking retry clears association', (tester) async {
      await buildPage(tester);

      expect(find.text(connectionRetryExplanationText), findsNothing);
      expect(find.text(connectionRetryButtonText), findsNothing);

      // Simulate the passage of time before the retry timer goes off.
      await tester.pump(connectionTimeout);

      // The progress bar prevents a `pumpAndSettle` from completing; so we
      // wait one more second for everything to settle.
      await tester.pump(Duration(seconds: 1));

      await tester.tap(find.text(connectionRetryButtonText));

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      );
    });
  });
}

/// Test localization that loads custom strings just for testing.
class ConnectingToCarPageLocalizations extends IntlStringLocalizations {
  @override
  String get doneButtonLabel => doneButtonText;

  @override
  String get cancelButtonLabel => cancelButtonText;

  @override
  String get connectionRetryExplanation => connectionRetryExplanationText;

  @override
  String get connectionRetryButton => connectionRetryButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(ConnectingToCarPageLocalizations());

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
      ConnectingToCarPageLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
