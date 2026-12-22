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

import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/routing/routes.dart' as routes;
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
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

import 'select_car_page_test.mocks.dart';

const refreshButtonText = 'refresh';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Select car page list', () {
    late ConnectionManager connectionManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    final discoveredCars = [Car('uuid1', 'Car 1'), Car('uuid2', 'Car 2')];

    void _mockConnectionManagerEnabled() {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => true);
    }

    void _mockConnectionManagerDisabled() {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => false);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      // By default, Bluetooth is on.
      _mockConnectionManagerEnabled();

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      ).thenAnswer((_) async => true);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      ).thenAnswer((_) async => true);
    });

    Future<void> buildPage(
      WidgetTester tester,
      List<Car> discoveredCars,
    ) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
          ],
          child: MaterialApp(
            home: SelectCarPage(discoveredCars: discoveredCars),
            localizationsDelegates: [SelectCarPageLocalizations.delegate],
            locale: const Locale('en', 'US'),
            routes: {routes.connectingToCarRoute: (_) => _FakeConnectingPage()},
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('displays discovered cars.', (tester) async {
      await buildPage(tester, discoveredCars);
      await tester.pump();

      // Should have an entry for each discovered car. The order does not
      // matter.
      for (final car in discoveredCars) {
        expect(find.text(car.name), findsOneWidget);
      }
    });

    testWidgets('adds discovered cars to list', (tester) async {
      await buildPage(tester, discoveredCars);
      await tester.pump();

      final newCar = Car('uuid4', 'newCar');
      final pageState = tester.state<SelectCarPageState>(
        find.byType(SelectCarPage),
      );
      pageState.onCarDiscovered(newCar);

      await tester.pumpAndSettle();

      expect(find.text(newCar.name), findsOneWidget);
    });

    testWidgets('navigates to bluetooth warning page if bluetooth turned off', (
      tester,
    ) async {
      await buildPage(tester, discoveredCars);

      // Turn off bluetooth.
      final pageState = tester.state<SelectCarPageState>(
        find.byType(SelectCarPage),
      );
      pageState.onBluetoothStateChanged(BluetoothState.off);
      _mockConnectionManagerDisabled();

      await tester.pumpAndSettle();

      // Expects navigation to the bluetooth warning page.
      verify(mockObserver.didPush(any, any));
      expect(find.byType(BluetoothWarningPage), findsOneWidget);
    });

    testWidgets('clears list if bluetooth toggled off', (tester) async {
      await buildPage(tester, discoveredCars);

      final pageState = tester.state<SelectCarPageState>(
        find.byType(SelectCarPage),
      );
      await tester.pump();

      pageState.onBluetoothStateChanged(BluetoothState.off);
      _mockConnectionManagerDisabled();

      await tester.pump();

      // The list should now be cleared, so no cars found.
      for (final car in discoveredCars) {
        expect(find.text(car.name), findsNothing);
      }
    });

    testWidgets('navigate to connecting to car page', (tester) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          discoveredCars[0].id,
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester, discoveredCars);
      await tester.pump();

      await tester.tap(find.text(discoveredCars[0].name));
      await tester.pump();

      // ProgressIndicator prevents pumpAndSettle from working, need to wait for
      // all the scheduled frame changes to be done.
      await tester.pump(Duration(seconds: 1));

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          discoveredCars[0].id,
        ),
      );
      verify(mockObserver.didPush(any, any));
      expect(find.byType(_FakeConnectingPage), findsOneWidget);
    });

    testWidgets('clears current association if back button clicked', (
      tester,
    ) async {
      await buildPage(tester, discoveredCars);
      await tester.pump();

      await tester.tap(find.byType(BackButton));
      await tester.pump();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.CLEAR_CURRENT_ASSOCIATION,
        ),
      );
    });

    testWidgets('clears car list if refresh button clicked', (tester) async {
      await buildPage(tester, discoveredCars);
      await tester.pump();

      await tester.tap(find.text(refreshButtonText));
      await tester.pump();

      // None of the discovered cars should be in the list anymore.
      for (final car in discoveredCars) {
        expect(find.text(car.name), findsNothing);
      }
    });

    testWidgets('repopulates car list after refresh button clicked', (
      tester,
    ) async {
      await buildPage(tester, discoveredCars);
      await tester.pump();

      await tester.tap(find.text(refreshButtonText));
      await tester.pump();

      // New car discovered after refresh button has been clicked.
      final newCar = Car('uuid4', 'newCar');
      final pageState = tester.state<SelectCarPageState>(
        find.byType(SelectCarPage),
      );
      pageState.onCarDiscovered(newCar);

      await tester.pumpAndSettle();

      expect(find.text(newCar.name), findsOneWidget);
    });
  });
}

/// Localization that loads custom strings.
class SelectCarPageLocalizations extends IntlStringLocalizations {
  // Simply return the name for this title so that it can be more easily
  // asserted.
  @override
  String vehicleFoundTitle(String name) => name;

  @override
  String get refreshCarListButtonLabel => refreshButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(SelectCarPageLocalizations());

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
      SelectCarPageLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}

/// A stand-in page for [routes.connectToCarRoute].
class _FakeConnectingPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container();
}
