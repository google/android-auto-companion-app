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
import 'package:android_auto_companion/screens/one_car_found_page.dart';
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

import 'one_car_found_page_test.mocks.dart';

const connectText = 'Connect';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('One car found page', () {
    late ConnectionManager connectionManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    final carToConnect = Car('uuid1', 'Car 1');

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

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      _mockBluetoothOn();
    });

    Future<void> buildPage(WidgetTester tester, Car car) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
          ],
          child: MaterialApp(
            home: OneCarFoundPage(carToConnect: car),
            localizationsDelegates: [
              OneCarFoundPageStringLocalizations.delegate,
            ],
            routes: {routes.connectingToCarRoute: (_) => _FakeConnectingPage()},
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('displays car name.', (tester) async {
      await buildPage(tester, carToConnect);
      await tester.pump();

      expect(find.text(carToConnect.name), findsOneWidget);
    });

    testWidgets('navigates to connecting page', (tester) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          carToConnect.id,
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester, carToConnect);
      await tester.pump();

      await tester.tap(find.text(connectText));
      await tester.pump();

      // ProgressIndicator prevents pumpAndSettle from working, need to wait for
      // all the scheduled frame changes to be done.
      await tester.pump(Duration(seconds: 1));

      verify(mockObserver.didPush(any, any));
      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.ASSOCIATE_CAR,
          carToConnect.id,
        ),
      );
      expect(find.byType(_FakeConnectingPage), findsOneWidget);
    });

    testWidgets('navigates to bluetooth warning page if bluetooth turned off', (
      tester,
    ) async {
      await buildPage(tester, carToConnect);

      final pageState = tester.state<OneCarFoundPageState>(
        find.byType(OneCarFoundPage),
      );
      pageState.onBluetoothStateChanged(BluetoothState.off);
      _mockBluetoothOff();

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(BluetoothWarningPage), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class OneCarFoundPageStringLocalizations extends IntlStringLocalizations {
  // Simply return the name for this title so that it can be more easily
  // asserted.
  @override
  String vehicleFoundTitle(String name) => name;

  @override
  String get connectButtonLabel => connectText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(OneCarFoundPageStringLocalizations());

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
      OneCarFoundPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}

/// A stand-in page for [routes.connectToCarRoute].
class _FakeConnectingPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container();
}
