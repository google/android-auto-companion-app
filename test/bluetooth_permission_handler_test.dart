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

import 'package:android_auto_companion/permission_handler.dart'
    as permission_handler;
import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils/mocks.dart';

const dialogTitleIos = 'iOS title';
const dialogContentIos = 'iOS content';
const dialogTitleAndroidSdk31 = 'Android title SDK 31';
const dialogContentAndroidSdk31 = 'Android content SDK 31';
const dialogTitleAndroidBeforeSdk31 = 'Android title before SDK 31';
const dialogContentAndroidBeforeSdk31 = 'Android content before SDK 31';
const dialogTitleAndroidBeforeSdk29 = 'Android title before SDK 29';
const dialogContentAndroidBeforeSdk29 = 'Android content before SDK 29';
const defaultAndroidSdkVersion = 26;

void main() {
  group('Bluetooth permission handler', () {
    setUp(() {
      mockAndroidSdkVersion(defaultAndroidSdkVersion);
    });

    /// Sets up a page for testing and initializes it with the Bluetooth
    /// permissions dialog.
    Future<void> buildPageAndShowDialog(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: _FakePage(),
          localizationsDelegates: [
            _BluetoothPermissionStringLocalizations.delegate,
          ],
          locale: Locale('en', 'US'),
        ),
      );
      final state = tester.state<_FakePageState>(find.byType(_FakePage));
      state.showDialog();
      await tester.pumpAndSettle();
    }

    testWidgets('displays iOS permission dialog', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      await buildPageAndShowDialog(tester);

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(dialogTitleIos), findsOneWidget);
      expect(find.text(dialogContentIos), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('displays Android permission dialog (SDK level >= 31) ', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      mockAndroidSdkVersion(31);

      await buildPageAndShowDialog(tester);

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(dialogTitleAndroidSdk31), findsOneWidget);
      expect(find.text(dialogContentAndroidSdk31), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('displays Android permission dialog (SDK level < 31) ', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      mockAndroidSdkVersion(30);

      await buildPageAndShowDialog(tester);

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(dialogTitleAndroidBeforeSdk31), findsOneWidget);
      expect(find.text(dialogContentAndroidBeforeSdk31), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('displays Android permission dialog (SDK level < 29)', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      mockAndroidSdkVersion(28);

      await buildPageAndShowDialog(tester);

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(dialogTitleAndroidBeforeSdk29), findsOneWidget);
      expect(find.text(dialogContentAndroidBeforeSdk29), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _BluetoothPermissionStringLocalizations extends IntlStringLocalizations {
  @override
  String versionNumberLabel(String versionNumber) => versionNumber;

  @override
  String get bluetoothPermissionAlertDialogTitleIos => dialogTitleIos;

  @override
  String get bluetoothPermissionAlertDialogContentIos => dialogContentIos;

  @override
  String get bluetoothPermissionAlertDialogTitleAndroid =>
      dialogTitleAndroidBeforeSdk31;

  @override
  String get bluetoothPermissionAlertDialogContentAndroid =>
      dialogContentAndroidBeforeSdk31;

  @override
  String get bluetoothPermissionAlertDialogTitleAndroidBeforeSdk29 =>
      dialogTitleAndroidBeforeSdk29;

  @override
  String get bluetoothPermissionAlertDialogContentAndroidBeforeSdk29 =>
      dialogContentAndroidBeforeSdk29;

  @override
  String get bluetoothPermissionAlertDialogTitleAndroidSdk31 =>
      dialogTitleAndroidSdk31;

  @override
  String get bluetoothPermissionAlertDialogContentAndroidSdk31 =>
      dialogContentAndroidSdk31;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_BluetoothPermissionStringLocalizations());

  static const LocalizationsDelegate<StringLocalizations> delegate =
      _TestStringLocalizationsDelegate();
}

class _TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  const _TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      _BluetoothPermissionStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}

/// Empty page that exposes a method for the Bluetooth permission dialog to
/// be shown.
class _FakePage extends StatefulWidget {
  @override
  State createState() => _FakePageState();
}

class _FakePageState extends State<_FakePage> {
  @override
  Widget build(BuildContext context) => Container();

  /// A passthrough for the [showBluetoothPermissionDialog] method.
  void showDialog() {
    permission_handler.showBluetoothPermissionDialog(context);
  }
}
