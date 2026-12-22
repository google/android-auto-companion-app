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
import 'package:android_auto_companion/routing/association_navigator_mixin.dart';
import 'package:android_auto_companion/routing/routes.dart' as routes;
import 'package:android_auto_companion/screens/association_error_page.dart';
import 'package:android_auto_companion/screens/car_details_page.dart';
import 'package:android_auto_companion/screens/pairing_code_page.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:android_auto_companion/values/messaging_sync_constants.dart'
    as messaging_sync_constants;
import 'package:android_auto_companion/values/trusted_device_constants.dart'
    as trusted_device_constants;
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../test_utils/test_string_localizations.dart';
import '../test_utils/util.dart';
import 'association_navigator_mixin_test.mocks.dart';

@GenerateNiceMocks([
  MockSpec<NavigatorObserver>(),
  MockSpec<MethodChannel>(),
  MockSpec<CalendarSyncService>(),
])
void main() {
  late AssociationManager _associationManager;
  late ConnectionManager _connectionManager;
  late TrustedDeviceManager trustedDeviceManager;
  late MessagingMethodChannelHandler messagingMethodChannelHandler;

  late MockMethodChannel mockMethodChannel;
  late MockCalendarSyncService mockCalendarSyncService;
  late MockMethodChannel mockTrustedDeviceMethodChannel;
  late MockMethodChannel messagingMockMethodChannel;

  group('Association navigator mixin', () {
    /// Sets up the [mockMethodChannel] to return results that are valid
    /// so that the [CarDetailsPage] will load. The values in these mocks are
    /// not used in test.
    void setupConnectionManagerMocks() {
      final associatedCars = [carToMap(Car('id', 'name'))];
      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_ASSOCIATED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars);

      when(
        mockMethodChannel.invokeListMethod(
          connected_device_constants.GET_CONNECTED_CARS,
        ),
      ).thenAnswer((_) async => associatedCars);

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
          connected_device_constants.IS_BLUETOOTH_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_MANAGED_PROFILE,
        ),
      ).thenAnswer((_) async => false);
    }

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

    /// Mocks the return value of [AssociationManager.isSetupProfile()] to be
    /// the given value.
    void mockIsSetupProfile(bool isSetupProfile) {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_SETUP_PROFILE,
          any,
        ),
      ).thenAnswer((_) async => isSetupProfile);
    }

    setUp(() {
      mockMethodChannel = MockMethodChannel();
      _connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      _associationManager = AssociationManager(_connectionManager);

      mockTrustedDeviceMethodChannel = MockMethodChannel();
      trustedDeviceManager = TrustedDeviceManager()
        ..setMockMethodChannel(mockTrustedDeviceMethodChannel);

      messagingMockMethodChannel = MockMethodChannel();
      messagingMethodChannelHandler = MessagingMethodChannelHandler()
        ..setMockMethodChannel(messagingMockMethodChannel);
      mockCalendarSyncService = MockCalendarSyncService();

      setUpStorageForTest();
      setupConnectionManagerMocks();
      mockIsSetupProfile(false);
      mockAllFeaturesDisabled();
    });

    /// Sets up the [_FakePage] for testing.
    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => _connectionManager),
            Provider<AssociationManager>(create: (_) => _associationManager),

            // The following providers are required by `CarDetailsPage`.
            Provider<LoggingManager>(create: (_) => LoggingManager()),
            Provider<TrustedDeviceManager>(create: (_) => trustedDeviceManager),
            Provider<CalendarSyncService>(
              create: (_) => mockCalendarSyncService,
            ),
            Provider<MessagingMethodChannelHandler>(
              create: (_) => messagingMethodChannelHandler,
            ),
            Provider<ApplicationStorage>(create: (_) => ApplicationStorage()),
            Provider<TrustedDeviceStorage>(
              create: (_) => TrustedDeviceStorage(),
            ),
          ],
          child: MaterialApp(
            home: _FakePage(),
            routes: {routes.connectingToCarRoute: (_) => _FakeConnectingPage()},
            localizationsDelegates: [TestStringLocalizations.delegate],
            locale: Locale('en', 'US'),
          ),
        ),
      );
    }

    testWidgets('navigates to error page when method called', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.navigateToAssociationErrorPage();

      await tester.pumpAndSettle();

      expect(find.byType(AssociationErrorPage), findsOneWidget);

      final errorPage = tester.widget<AssociationErrorPage>(
        find.byType(AssociationErrorPage),
      );
      expect(errorPage.error, AssociationError.unknown);
    });

    testWidgets('navigates to error page with right error passed to method', (
      tester,
    ) async {
      await buildPage(tester);

      final error = AssociationError.peerRemovedOnCar;
      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.navigateToAssociationErrorPage(error: error);

      await tester.pumpAndSettle();

      expect(find.byType(AssociationErrorPage), findsOneWidget);

      final errorPage = tester.widget<AssociationErrorPage>(
        find.byType(AssociationErrorPage),
      );
      expect(errorPage.error, error);
    });

    testWidgets('navigates to error page with right error', (tester) async {
      await buildPage(tester);

      final error = AssociationError.peerRemovedOnCar;
      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.error, error: error),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AssociationErrorPage), findsOneWidget);

      final errorPage = tester.widget<AssociationErrorPage>(
        find.byType(AssociationErrorPage),
      );
      expect(errorPage.error, error);
    });

    testWidgets('navigates to connecting page when state is starting', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.handshaking),
      );

      await tester.pumpAndSettle();

      expect(find.byType(_FakeConnectingPage), findsOneWidget);
    });

    testWidgets('navigates to pairing code page if state is pin confirmation', (
      tester,
    ) async {
      await buildPage(tester);

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(
          state: AssociationState.pinConfirmation,
          pairingCode: '123',
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(PairingCodePage), findsOneWidget);
    });

    testWidgets('navigates to pairing code page with right PIN', (
      tester,
    ) async {
      await buildPage(tester);

      final pairingCode = '123';

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(
          state: AssociationState.pinConfirmation,
          pairingCode: pairingCode,
        ),
      );

      await tester.pumpAndSettle();

      final pairingCodePage = tester.widget<PairingCodePage>(
        find.byType(PairingCodePage),
      );
      expect(pairingCodePage.pairCode, pairingCode);
    });

    testWidgets('navigates to car details page if state is associated', (
      tester,
    ) async {
      await buildPage(tester);
      mockIsSetupProfile(false);

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(
          state: AssociationState.associated,
          car: Car('id', 'name'),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(CarDetailsPage), findsOneWidget);
    });

    testWidgets('navigates to car details page with current car', (
      tester,
    ) async {
      await buildPage(tester);
      mockIsSetupProfile(false);

      final car = Car('id', 'name');

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.associated, car: car),
      );

      await tester.pumpAndSettle();

      final carDetailsPage = tester.widget<CarDetailsPage>(
        find.byType(CarDetailsPage),
      );
      expect(carDetailsPage.currentCar, car);
    });

    testWidgets('does nothing when state is cancelled', (tester) async {
      await buildPage(tester);

      final pageState = tester.state<_FakePageState>(find.byType(_FakePage));
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.cancelled),
      );

      await tester.pumpAndSettle();

      expect(find.byType(_FakePage), findsOneWidget);
    });
  });
}

/// A stand-in page for [routes.connectToCarRoute].
class _FakeConnectingPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container();
}

/// Empty page whose [State] will pull in the [AssociationNavigatorMixin].
class _FakePage extends StatefulWidget {
  @override
  State createState() => _FakePageState();
}

class _FakePageState extends State<_FakePage> with AssociationNavigatorMixin {
  @override
  Widget build(BuildContext context) => Container();
}
