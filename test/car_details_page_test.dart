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
import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/logging_manager.dart';
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/screens/car_details_page.dart';
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/screens/qr_scanner_page.dart';
import 'package:android_auto_companion/screens/rename_car_page.dart';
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
import 'package:android_auto_companion/values/messaging_sync_constants.dart'
    as messaging_sync_constants;
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'car_details_page_test.mocks.dart';
import 'test_utils/mocks.dart';
import 'test_utils/util.dart';

// These text constants should be used to override the strings in
// CarDetailsPageStringLocalizations, which provides the resources to the
// rendered CarDetailsPage in test.
const addCarButtonText = 'Connect to a new car';
const bluetoothOffText = 'Bluetooth is turned off';
const cancelButtonText = 'Cancel';
const connectCarButtonText = 'Connect car';
const connectedStateText = 'is connected';
const detectedStateText = 'Connecting to';
const disconnectedStateText = 'Looking for';
const peerRemovedPairingInfoText = 'Go to Settings';
const experimentalFeaturesText = 'Experimental features';
const googleServicesConnectAnywayButtonText = 'Connect anyway';
const googleServicesContinueButtonText = 'Continue';
const googleServicesGetStartedButtonText = 'Get started';
const messagingTitleText = 'Messaging title';
const remoteSetupFeatureItemText = 'remote setup';
const removeButtonText = 'Remove';
const reportIssueButtonText = 'Report an Issue';
const shareLogsButtonText = 'Share';
const skipButtonText = 'Done';
const versionNumber = '0.0.1';

const swipingRightOffset = Offset(400, 0);
const swipingLeftOffset = Offset(-400, 0);

@GenerateNiceMocks([
  MockSpec<CalendarSyncService>(),
  MockSpec<MethodChannel>(),
  MockSpec<NavigatorObserver>(),
])
void main() {
  group('Car details page', () {
    final currentCar = Car('id1', 'carName1');
    final otherAssociatedCar = Car('id2', 'carName2');
    final longNameCar = Car('id3', 'car11111111112222222222');
    final associatedCars = [currentCar, otherAssociatedCar, longNameCar];

    late ConnectionManager connectionManager;
    late TrustedDeviceManager trustedDeviceManager;
    late LoggingManager loggingManager;
    late MessagingMethodChannelHandler messagingMethodChannelHandler;
    late ApplicationStorage appStorage;
    late TrustedDeviceStorage trustedDeviceStorage;

    late MockCalendarSyncService mockCalendarSyncService;
    late MockMethodChannel mockMethodChannel;
    late MockMethodChannel mockTrustedDeviceMethodChannel;
    late MockMethodChannel mockLoggingMethodChannel;
    late MockMethodChannel messagingMockMethodChannel;
    late MockNavigatorObserver mockObserver;

    void mockAllFeaturesDisabled() {
      when(mockCalendarSyncService.isCarEnabled(carId: anyNamed('carId')))
          .thenAnswer((_) async => false);

      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          any,
        ),
      ).thenAnswer((_) async => false);

      when(
        mockTrustedDeviceMethodChannel.invokeMethod(
          trusted_device_constants.IS_TRUSTED_DEVICE_ENROLLED,
          any,
        ),
      ).thenAnswer((_) async => false);
    }

    void _mockIsManagedProfile(bool isManagedProfile) {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_MANAGED_PROFILE,
        ),
      ).thenAnswer((_) async => isManagedProfile);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      setUpStorageForTest();
      appStorage = ApplicationStorage();
      trustedDeviceStorage = TrustedDeviceStorage();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      mockTrustedDeviceMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockTrustedDeviceMethodChannel);

      mockLoggingMethodChannel = MockMethodChannel();
      loggingManager = LoggingManager()
        ..setMockMethodChannel(mockLoggingMethodChannel);
      messagingMockMethodChannel = MockMethodChannel();
      messagingMethodChannelHandler = MessagingMethodChannelHandler()
        ..setMockMethodChannel(messagingMockMethodChannel);
      mockCalendarSyncService = MockCalendarSyncService();

      mockPackageInfo(versionNumber);
      mockAllFeaturesDisabled();

      when(
        mockLoggingMethodChannel.invokeMethod(
          logging_constants.IS_LOG_SHARING_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_ASSOCIATED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars.map(carToMap).toList());

      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars.map(carToMap).toList());

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_QR_CODE_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_CAMERA_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_NOTIFICATION_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => true);

      _mockIsManagedProfile(false);
    });

    Future<void> buildPage(WidgetTester tester, {Car? car}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
            Provider<LoggingManager>(create: (_) => loggingManager),
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<CalendarSyncService>(
              create: (_) => mockCalendarSyncService,
            ),
            Provider<MessagingMethodChannelHandler>(
              create: (_) => messagingMethodChannelHandler,
            ),
            Provider<ApplicationStorage>(create: (_) => appStorage),
            Provider<TrustedDeviceStorage>(create: (_) => trustedDeviceStorage),
          ],
          child: MaterialApp(
            theme: ThemeData(useMaterial3: false),
            home: CarDetailsPage(currentCar: car),
            localizationsDelegates: [
              CarDetailsPageStringLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('messaging feature not shown in iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await buildPage(tester, car: currentCar);

      expect(find.text(messagingTitleText), findsNothing);
      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
      'tapping connect car button opens QR scanner after promotional page',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            connected_device_constants.IS_QR_CODE_SUPPORTED,
          ),
        ).thenAnswer((_) async => true);
        await appStorage.setDisplayedGoogleServicesPromotionalPage();
        await buildPage(tester, car: null);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        await tester.tap(find.text(connectCarButtonText));
        await tester.pumpAndSettle();

        expect(find.byType(QRScannerPage), findsOneWidget);
      },
    );

    testWidgets(
      'tapping connect car button opens LookingForCarPage after promotional '
      'page, when QR code is not supported',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            connected_device_constants.IS_QR_CODE_SUPPORTED,
          ),
        ).thenAnswer((_) async => false);
        await appStorage.setDisplayedGoogleServicesPromotionalPage();
        await buildPage(tester, car: null);

        await tester.tap(find.text(connectCarButtonText));
        await tester.pumpAndSettle();

        expect(find.byType(LookingForCarPage), findsOneWidget);
      },
    );

    testWidgets(
      'shortens the car name on display if it is longer than 16 characters',
      (tester) async {
        await buildPage(tester, car: longNameCar);
        await tester.pumpAndSettle();
        expect(find.textContaining('car111111111122\u2026'), findsOneWidget);
      },
    );

    testWidgets(
      'populates correct label according to result of query to connection '
      'manager',
      (tester) async {
        await buildPage(tester, car: currentCar);
        await tester.pumpAndSettle();

        expect(find.textContaining(connectedStateText), findsOneWidget);
      },
    );

    testWidgets('initially displays cars as disconnected', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);

      await buildPage(tester, car: currentCar);
      await tester.pump();

      expect(find.textContaining(disconnectedStateText), findsOneWidget);
    });

    testWidgets('initially displays cars as connected', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars.map(carToMap).toList());

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      expect(find.textContaining(connectedStateText), findsOneWidget);
    });

    testWidgets('updates connection status when car disconnects', (
      tester,
    ) async {
      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      // Now update connection statuses.
      final connectionCallback =
          tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.disconnected,
      );
      // Has to be 'pump()' instead of 'pumpAndSettle()' because the existence
      // of a CircularProgressIndicator on the CarDetailsPage would cause the
      // call to time out.
      await tester.pump();

      expect(find.textContaining(disconnectedStateText), findsOneWidget);
    });

    testWidgets('updates connection status when car connects', (tester) async {
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
      await buildPage(tester, car: currentCar);
      await tester.pump();

      // Now update connection statuses.
      final connectionCallback =
          tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.connected,
      );
      await tester.pumpAndSettle();

      expect(find.textContaining(connectedStateText), findsOneWidget);
    });

    testWidgets('updates connection status on peerRemovedPairingInfo', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
      await buildPage(tester, car: currentCar);
      await tester.pump();

      // Now update connection statuses.
      final connectionCallback =
          tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.peerRemovedPairingInfo,
      );
      await tester.pump();

      expect(find.textContaining(peerRemovedPairingInfoText), findsOneWidget);
    });

    testWidgets('updates connection status when car is detected', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
      await buildPage(tester, car: currentCar);
      await tester.pump();

      // Now update connection statuses.
      final connectionCallback =
          tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.detected,
      );
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.connected,
      );
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.detected,
      );

      await tester.pump();
      expect(find.textContaining(detectedStateText), findsOneWidget);
    });

    testWidgets(
      'updates connection status when car is detected then connected',
      (tester) async {
        when(
          mockMethodChannel.invokeListMethod(
            connected_device_constants.GET_CONNECTED_CARS,
          ),
        ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
        await buildPage(tester, car: currentCar);
        await tester.pump();

        // Now update connection statuses.
        final connectionCallback =
            tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
        connectionCallback.onCarConnectionStatusChange(
          currentCar.id,
          CarConnectionStatus.detected,
        );
        connectionCallback.onCarConnectionStatusChange(
          currentCar.id,
          CarConnectionStatus.connected,
        );
        await tester.pumpAndSettle();

        expect(find.textContaining(connectedStateText), findsOneWidget);
      },
    );

    testWidgets('updates connection status if bluetooth turned off', (
      tester,
    ) async {
      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();
      final pageState = tester.state<CarDetailsPageState>(
        find.byType(CarDetailsPage),
      );
      final connectionCallback =
          tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;

      pageState.onBluetoothStateChanged(BluetoothState.off);
      connectionCallback.onCarConnectionStatusChange(
        currentCar.id,
        CarConnectionStatus.disconnected,
      );
      await tester.pump();

      // Bluetooth status takes precedence over a disconnected car.
      expect(find.text(bluetoothOffText), findsOneWidget);
    });

    testWidgets(
      'updates connection status duplicate car connects then disconnects',
      (tester) async {
        await buildPage(tester, car: currentCar);
        await tester.pumpAndSettle();

        expect(find.textContaining(connectedStateText), findsOneWidget);

        final connectionCallback =
            tester.state(find.byType(CarDetailsPage)) as ConnectionCallback;
        connectionCallback.onCarConnectionStatusChange(
          currentCar.id,
          CarConnectionStatus.connected,
        );
        connectionCallback.onCarConnectionStatusChange(
          currentCar.id,
          CarConnectionStatus.disconnected,
        );
        await tester.pump();

        expect(find.textContaining(disconnectedStateText), findsOneWidget);
      },
    );

    testWidgets('tapping hamburger menu shows bottom sheet', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('tapping current car closes bottom sheet', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TextButton, currentCar.name));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets(
      'tapping other associated car replaces current car and closes bottom '
      'sheet',
      (tester) async {
        await buildPage(tester, car: currentCar);
        await tester.tap(find.byIcon(Icons.menu_outlined));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.widgetWithText(TextButton, otherAssociatedCar.name),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(TextButton, otherAssociatedCar.name),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsNothing);
        expect(find.textContaining(otherAssociatedCar.name), findsOneWidget);
      },
    );

    testWidgets('navigate to rename car page when swiping car to right', (
      tester,
    ) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      await tester.drag(
        find.widgetWithText(TextButton, currentCar.name),
        swipingRightOffset,
      );
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(RenameCarPage), findsOneWidget);
    });

    testWidgets('updates name after rename', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      await tester.drag(
        find.widgetWithText(TextButton, currentCar.name),
        swipingRightOffset,
      );
      await tester.pumpAndSettle();

      expect(find.byType(RenameCarPage), findsOneWidget);

      // Simulate a rename.
      final newName = 'new name';
      final renamedCar = Car(currentCar.id, newName);
      final associatedCars = [renamedCar, otherAssociatedCar];

      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_ASSOCIATED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars.map(carToMap).toList());

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.textContaining(currentCar.name), findsNothing);
      expect(find.textContaining(newName), findsOneWidget);
    });

    testWidgets('does not display experimental features', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.text(experimentalFeaturesText), findsNothing);
    });

    testWidgets('render correct car list in bottom sheet', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.text(currentCar.name), findsOneWidget);
      expect(find.text(otherAssociatedCar.name), findsOneWidget);
      expect(find.text(longNameCar.name), findsOneWidget);
    });

    testWidgets('no issue reporting button in dev panel', (tester) async {
      when(
        mockLoggingMethodChannel.invokeMethod(
          logging_constants.IS_LOG_SHARING_SUPPORTED,
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester, car: currentCar);
      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.text(reportIssueButtonText), findsNothing);
    });

    testWidgets('render issue reporting button in dev panel', (tester) async {
      when(
        mockLoggingMethodChannel.invokeMethod(
          logging_constants.IS_LOG_SHARING_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester, car: currentCar);
      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.text(reportIssueButtonText), findsOneWidget);
    });

    testWidgets('navigates to QRScannerPage from bottom sheet', (tester) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_QR_CODE_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));

      await tester.tap(find.text(addCarButtonText));
      await tester.pumpAndSettle();

      expect(find.byType(QRScannerPage), findsOneWidget);
    });

    testWidgets(
      'navigates to LookingForCarPage from bottom sheet if QR not supported',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            connected_device_constants.IS_QR_CODE_SUPPORTED,
          ),
        ).thenAnswer((_) async => false);

        await buildPage(tester, car: currentCar);
        await tester.tap(find.byIcon(Icons.menu_outlined));
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));

        await tester.tap(find.text(addCarButtonText));
        await tester.pumpAndSettle();

        expect(find.byType(LookingForCarPage), findsOneWidget);
      },
    );

    testWidgets('show log files selection dialog', (tester) async {
      when(
        mockLoggingMethodChannel.invokeMethod(
          logging_constants.IS_LOG_SHARING_SUPPORTED,
        ),
      ).thenAnswer((_) async => true);

      final fileNames = ['First File', 'Second File', 'Third File'];
      when(
        mockLoggingMethodChannel.invokeListMethod(
          logging_constants.GET_LOG_FILE_NAMES,
        ),
      ).thenAnswer((_) async => fileNames);

      await buildPage(tester, car: currentCar);
      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      await tester.tap(find.text(reportIssueButtonText));
      await tester.pumpAndSettle();

      verify(
        mockLoggingMethodChannel.invokeListMethod(
          logging_constants.GET_LOG_FILE_NAMES,
        ),
      );

      for (final name in fileNames) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text(shareLogsButtonText), findsOneWidget);
      expect(find.text(cancelButtonText), findsOneWidget);
    });

    testWidgets('navigate to car details page after removing one car', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_ASSOCIATION,
          currentCar.id,
        ),
      ).thenAnswer((_) async {
        when(
          mockMethodChannel.invokeListMethod(
            connected_device_constants.GET_ASSOCIATED_CARS,
          ),
        ).thenAnswer((_) async => <Map<dynamic, dynamic>>[]);
      });

      await buildPage(tester, car: currentCar);

      // Open bottom sheet
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      // Open remove car dialog
      await tester.drag(
        find.widgetWithText(TextButton, currentCar.name),
        swipingLeftOffset,
      );
      await tester.pumpAndSettle();

      // Confirm the remove and verify the associated car has been removed.
      await tester.tap(find.text(removeButtonText));
      await tester.pumpAndSettle();
      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_ASSOCIATION,
          currentCar.id,
        ),
      );
      expect(find.byType(CarDetailsPage), findsOneWidget);
      expect(
        tester.widget<CarDetailsPage>(find.byType(CarDetailsPage)).currentCar,
        equals(null),
      );
    });

    testWidgets('after removing one car, stay with the other association', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_ASSOCIATION,
          currentCar.id,
        ),
      ).thenAnswer((_) async {
        when(
          mockMethodChannel.invokeListMethod(
            connected_device_constants.GET_ASSOCIATED_CARS,
          ),
        ).thenAnswer((_) async => [otherAssociatedCar].map(carToMap).toList());
      });

      await buildPage(tester, car: currentCar);

      // Open bottom sheet
      await tester.tap(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      // Open remove car dialog
      await tester.drag(
        find.widgetWithText(TextButton, currentCar.name),
        swipingLeftOffset,
      );
      await tester.pumpAndSettle();

      // Confirm the remove and verify the associated car has been removed.
      await tester.tap(find.text(removeButtonText));
      await tester.pumpAndSettle();

      expect(find.textContaining(otherAssociatedCar.name), findsOneWidget);
    });

    testWidgets('Stores the last selected car', (tester) async {
      expect(
        await appStorage.fetchLastSelectedCarId(),
        isNot(equals(currentCar.id)),
      );

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      expect(await appStorage.fetchLastSelectedCarId(), equals(currentCar.id));
    });

    testWidgets('skips storing the last selected with no connected car', (
      tester,
    ) async {
      final lastSelected = await appStorage.fetchLastSelectedCarId();

      await buildPage(tester, car: null);
      await tester.pumpAndSettle();

      expect(await appStorage.fetchLastSelectedCarId(), equals(lastSelected));
    });

    testWidgets('displays Connect Car button with no connected car', (
      tester,
    ) async {
      await buildPage(tester, car: null);

      expect(find.text(connectCarButtonText), findsOneWidget);
    });

    testWidgets('hides hamburger menu with no connected car', (tester) async {
      await buildPage(tester, car: null);

      expect(find.byIcon(Icons.menu_outlined), findsNothing);
    });

    testWidgets('long-pressing hamburger menu shows a dev panel bottom sheet', (
      tester,
    ) async {
      await buildPage(tester, car: currentCar);

      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets(
      'long-pressing connect car button shows a dev panel bottom sheet',
      (tester) async {
        await buildPage(tester, car: null);

        await tester.longPress(find.text(connectCarButtonText));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
      },
    );

    testWidgets('displays version number in dev panel', (tester) async {
      await buildPage(tester, car: currentCar);

      expect(find.text(versionNumber), findsNothing);

      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.text(versionNumber), findsOneWidget);
    });

    testWidgets('render skip button in dev panel', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      expect(find.text(skipButtonText), findsOneWidget);
    });

    testWidgets('pressing skip button closes bottom sheet', (tester) async {
      await buildPage(tester, car: currentCar);
      await tester.longPress(find.byIcon(Icons.menu_outlined));
      await tester.pumpAndSettle();

      final skipButtonFinder = find.text(skipButtonText);
      await tester.tap(skipButtonFinder);
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class CarDetailsPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get addCarButtonLabel => addCarButtonText;

  @override
  String get bluetoothDisabled => bluetoothOffText;

  @override
  String get cancelButtonLabel => cancelButtonText;

  @override
  String get connectCarButtonLabel => connectCarButtonText;

  @override
  String get connectedState => connectedStateText;

  @override
  String get detectedState => detectedStateText;

  @override
  String get disconnectedState => disconnectedStateText;

  @override
  String get peerRemovedPairingInfoContent => peerRemovedPairingInfoText;

  @override
  String get experimentalFeaturesLabel => experimentalFeaturesText;

  @override
  String get googleServicesConnectAnywayButton =>
      googleServicesConnectAnywayButtonText;

  @override
  String get googleServicesContinueButton => googleServicesContinueButtonText;

  @override
  String get googleServicesGetStartedButton =>
      googleServicesGetStartedButtonText;

  @override
  String get messagingTitle => messagingTitleText;

  @override
  String get removeButtonLabel => removeButtonText;

  @override
  String get reportIssueButtonLabel => reportIssueButtonText;

  @override
  String get shareLogsButtonLabel => shareLogsButtonText;

  @override
  String get skipButtonLabel => skipButtonText;

  @override
  String versionNumberLabel(String versionNumber) => versionNumber;

  @override
  String get remoteSetupFeatureItemTitle => remoteSetupFeatureItemText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(CarDetailsPageStringLocalizations());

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
      CarDetailsPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
