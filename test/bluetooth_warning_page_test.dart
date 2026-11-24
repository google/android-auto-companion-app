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
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'bluetooth_warning_page_test.mocks.dart';

const openSettingsText = 'Open settings';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Bluetooth warning page', () {
    late ConnectionManager connectionManager;
    late MockNavigatorObserver mockObserver;
    late MockMethodChannel mockMethodChannel;

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      // Default mock for `invokeMethod` so that `Null` is not returned.
      when(mockMethodChannel.invokeMethod<bool>(any, any))
          .thenAnswer((_) async => true);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
          ],
          child: MaterialApp(
            home: BluetoothWarningPage(),
            localizationsDelegates: [
              BluetoothWarningPageStringLocalizations.delegate,
            ],
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('navigates to settings if button clicked', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      await buildPage(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text(openSettingsText));
      await tester.pump();

      verify(mockMethodChannel.invokeMethod(constants.OPEN_BLUETOOTH_SETTINGS));

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('does not show settings button for iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(openSettingsText), findsNothing);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('clears enrollments when back button pressed', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(constants.CLEAR_CURRENT_ASSOCIATION),
      );
    });

    testWidgets('clears enrollment when Bluetooth turned on', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final pageState = tester.state<BluetoothWarningPageState>(
        find.byType(BluetoothWarningPage),
      );
      pageState.onBluetoothStateChanged(BluetoothState.on);

      verify(
        mockMethodChannel.invokeMethod(constants.CLEAR_CURRENT_ASSOCIATION),
      );
    });

    testWidgets('does nothing if Bluetooth state is not on', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final pageState = tester.state<BluetoothWarningPageState>(
        find.byType(BluetoothWarningPage),
      );
      pageState.onBluetoothStateChanged(BluetoothState.off);
      pageState.onBluetoothStateChanged(BluetoothState.error);

      verifyNever(
        mockMethodChannel.invokeMethod(constants.CLEAR_CURRENT_ASSOCIATION),
      );
    });

    testWidgets('cleaers enrollment if app resumes and Bluetooth on', (
      tester,
    ) async {
      when(mockMethodChannel.invokeMethod(constants.IS_BLUETOOTH_ENABLED))
          .thenAnswer((_) async => true);

      await buildPage(tester);
      await tester.pumpAndSettle();

      final pageState = tester.state<BluetoothWarningPageState>(
        find.byType(BluetoothWarningPage),
      );
      pageState.didChangeAppLifecycleState(AppLifecycleState.resumed);

      // Using pumpAndSettle since `didChangeAppLifecycleState` is async.
      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(constants.CLEAR_CURRENT_ASSOCIATION),
      );
    });

    testWidgets('does nothing if app resumes and Bluetooth off', (
      tester,
    ) async {
      when(mockMethodChannel.invokeMethod(constants.IS_BLUETOOTH_ENABLED))
          .thenAnswer((_) async => false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      final pageState = tester.state<BluetoothWarningPageState>(
        find.byType(BluetoothWarningPage),
      );
      pageState.didChangeAppLifecycleState(AppLifecycleState.resumed);

      verifyNever(
        mockMethodChannel.invokeMethod(constants.CLEAR_CURRENT_ASSOCIATION),
      );
    });
  });
}

/// Test localization that loads custom strings just for testing.
class BluetoothWarningPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get openSettingsLabel => openSettingsText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(BluetoothWarningPageStringLocalizations());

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
      BluetoothWarningPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
