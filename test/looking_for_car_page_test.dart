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

import 'dart:async';

import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/models/association_data.dart';
import 'package:android_auto_companion/routing/routes.dart' as routes;
import 'package:android_auto_companion/screens/association_error_page.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/screens/one_car_found_page.dart';
import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/screens/select_car_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:quiver/testing/async.dart';

import 'looking_for_car_page_test.mocks.dart';
import 'test_utils/mocks.dart';

const _connectCarButtonText = 'Connect car';
const _namePrefix = 'namePrefix';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  late ConnectionManager connectionManager;

  late MockMethodChannel mockMethodChannel;
  late MockNavigatorObserver mockObserver;

  group('Looking for car page', () {
    void _mockBluetoothOn() {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => true);
    }

    void _mockBluetoothOff() {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => false);
    }

    void _mockBluetoothPermissionGranted(bool isGranted) {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => isGranted);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      mockAndroidSdkVersion(31);
      _mockBluetoothOn();
      _mockBluetoothPermissionGranted(true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      ).thenAnswer((_) async => true);
    });

    Future<void> buildPage(
      WidgetTester tester, {
      bool enableScanDelay = false,
    }) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
          ],
          child: MaterialApp(
            home: LookingForCarPage(enableScanDelay: enableScanDelay),
            localizationsDelegates: [
              LookingForCarPageStringLocalizations.delegate,
            ],
            routes: {routes.connectingToCarRoute: (_) => _FakeConnectingPage()},
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets(
      'navigates to bluetooth warning page if bluetooth turned off ',
      (tester) async {
        await buildPage(tester, enableScanDelay: true);

        final pageState = tester.state<LookingForCarPageState>(
          find.byType(LookingForCarPage),
        );
        pageState.onBluetoothStateChanged(BluetoothState.off);
        _mockBluetoothOff();

        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(BluetoothWarningPage), findsOneWidget);
      },
    );

    testWidgets('shows association error page on scan error', (tester) async {
      await buildPage(tester, enableScanDelay: true);

      final pageState = tester.state<LookingForCarPageState>(
        find.byType(LookingForCarPage),
      );
      pageState.onDiscoveryError();

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(AssociationErrorPage), findsOneWidget);
    });

    testWidgets('navigates to OneCarFoundPage if only one car found', (
      tester,
    ) async {
      await buildPage(tester, enableScanDelay: true);
      await tester.pumpAndSettle();

      FakeAsync().run((async) {
        final pageState = tester.state<LookingForCarPageState>(
          find.byType(LookingForCarPage),
        );
        pageState.onCarDiscovered(Car('id', 'name'));

        // Wait for page navigation timer to go off.
        async.elapse(Duration(seconds: 2));
      });

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(OneCarFoundPage), findsOneWidget);
    });

    testWidgets('navigates to OneCarFoundPage if enableScanDelay is false', (
      tester,
    ) async {
      await buildPage(tester, enableScanDelay: false);
      await tester.pumpAndSettle();

      FakeAsync().run((async) {
        final pageState = tester.state<LookingForCarPageState>(
          find.byType(LookingForCarPage),
        );

        // Two cars discovered, but the second call should be ignored.
        pageState.onCarDiscovered(Car('id', 'name'));
        pageState.onCarDiscovered(Car('id2', 'name2'));

        // Wait for page navigation timer to go off.
        async.elapse(Duration(seconds: 2));
      });

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(OneCarFoundPage), findsOneWidget);
    });

    testWidgets('navigates to SelectCarPage if only multiple cars found', (
      tester,
    ) async {
      await buildPage(tester, enableScanDelay: true);
      await tester.pumpAndSettle();

      FakeAsync().run((async) {
        final pageState = tester.state<LookingForCarPageState>(
          find.byType(LookingForCarPage),
        );

        pageState.onCarDiscovered(Car('id', 'name'));
        pageState.onCarDiscovered(Car('id2', 'name2'));

        // Wait for page navigation timer to go off.
        async.elapse(Duration(seconds: 2));
      });

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(SelectCarPage), findsOneWidget);
    });

    testWidgets('ignores cars discovered outside of timer', (tester) async {
      await buildPage(tester, enableScanDelay: true);
      await tester.pumpAndSettle();

      FakeAsync().run((async) {
        final pageState = tester.state<LookingForCarPageState>(
          find.byType(LookingForCarPage),
        );

        pageState.onCarDiscovered(Car('id', 'name'));

        // Wait for page navigation timer to go off.
        async.elapse(Duration(seconds: 2));

        pageState.onCarDiscovered(Car('id2', 'name2'));
      });

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(OneCarFoundPage), findsOneWidget);
      expect(find.byType(SelectCarPage), findsNothing);
    });

    testWidgets('navigates to connecting if one car is selected', (
      tester,
    ) async {
      await buildPage(tester, enableScanDelay: true);

      final pageState = tester.state<LookingForCarPageState>(
        find.byType(LookingForCarPage),
      );
      pageState.onAssociationDataChanged(
        AssociationData(state: AssociationState.handshaking),
      );

      // Waiting for next page to pop up.
      await tester.pump();
      // ProgressIndicator prevents pumpAndSettle from working, need to wait for
      // all the scheduled frame changes to be done.
      await tester.pump(Duration(seconds: 1));

      verify(mockObserver.didPush(any, any));
      expect(find.byType(_FakeConnectingPage), findsOneWidget);
    });

    testWidgets(
      'displays iOS permission dialog if bluetooth permission not granted',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        _mockBluetoothPermissionGranted(false);

        await buildPage(tester);
        await tester.pumpAndSettle();

        expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

        // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
        // error, which will be checked before `tearDown()`.
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets('displays Android permission dialog if bluetooth '
        'permission not granted', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      _mockBluetoothPermissionGranted(false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
      'dismiss permission dialog after permission is granted on app resume ',
      (tester) async {
        _mockBluetoothPermissionGranted(false);

        await buildPage(tester);
        await tester.pumpAndSettle();

        expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

        _mockBluetoothPermissionGranted(true);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        await tester.pumpAndSettle();
        expect(find.byType(OpenSettingsAlertDialog), findsNothing);
      },
    );

    testWidgets('starts scanning after permission granted and app resumed', (
      tester,
    ) async {
      _mockBluetoothPermissionGranted(false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

      _mockBluetoothPermissionGranted(true);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          _namePrefix,
        ),
      );
    });

    testWidgets('only shows one permission dialog when resuming', (
      tester,
    ) async {
      _mockBluetoothPermissionGranted(false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

      // Resuming but not granting permission.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await tester.pumpAndSettle();

      // Ensure there are not multiple dialog displayed.
      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
    });

    testWidgets(
      'does not start scanning if permissions not granted after resuming',
      (tester) async {
        _mockBluetoothPermissionGranted(false);

        await buildPage(tester);
        await tester.pumpAndSettle();

        expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

        // Resuming but not granting permission.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        await tester.pumpAndSettle();

        verifyNever(
          mockMethodChannel.invokeMethod(
            connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
            any,
          ),
        );
      },
    );

    testWidgets('does not restart scanning on rebuild', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      // Trigger another build pass.
      await buildPage(tester, enableScanDelay: true);
      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          _namePrefix,
        ),
      ).called(1);
    });

    testWidgets('does not throw if unmounted before scan checks complete', (
      tester,
    ) async {
      final btEnabledCompleter = Completer<bool>();
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) => btEnabledCompleter.future);

      await buildPage(tester);

      // Replace the route while _scanForCarsToAssociate is suspended.
      await tester.pumpWidget(Container());
      btEnabledCompleter.complete(true);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      verifyNever(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      );
    });
  });
}

/// Test localization that loads custom strings just for testing.
class LookingForCarPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get connectCarButtonLabel => _connectCarButtonText;

  @override
  String get associationNamePrefix => _namePrefix;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(LookingForCarPageStringLocalizations());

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
      LookingForCarPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}

/// A stand-in page for [routes.connectToCarRoute].
class _FakeConnectingPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container();
}
