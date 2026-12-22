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

const dialogTitle = 'dialog title';
const dialogContent = 'dialog content';
const cancelButtonText = 'cancel';

void main() {
  group('Camera permission handler', () {
    /// Sets up a page for testing and initializes it with the camera
    /// permissions dialog.
    Future<void> buildPageAndShowDialog(
      WidgetTester tester, {
      VoidCallback? onCancelPressed,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: _FakePage(),
          localizationsDelegates: [
            _CameraPermissionStringLocalizations.delegate,
          ],
          locale: Locale('en', 'US'),
        ),
      );
      final state = tester.state<_FakePageState>(find.byType(_FakePage));
      state.showDialog(onCancelPressed: onCancelPressed);
      await tester.pumpAndSettle();
    }

    testWidgets('displays Android permission dialog', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      await buildPageAndShowDialog(tester);

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(dialogTitle), findsOneWidget);
      expect(find.text(dialogContent), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('receives callback when dialog is cancelled', (tester) async {
      var isCancelled = false;
      await buildPageAndShowDialog(
        tester,
        onCancelPressed: () => isCancelled = true,
      );
      await tester.tap(find.text(cancelButtonText));

      expect(isCancelled, equals(true));
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _CameraPermissionStringLocalizations extends IntlStringLocalizations {
  @override
  String versionNumberLabel(String versionNumber) => versionNumber;

  @override
  String get cameraPermissionAlertDialogTitle => dialogTitle;

  @override
  String get cameraPermissionAlertDialogContent => dialogContent;

  @override
  String get cancelButtonLabel => cancelButtonText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_CameraPermissionStringLocalizations());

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
      _CameraPermissionStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}

/// Empty page that exposes a method for the camera permission dialog to be
/// shown.
class _FakePage extends StatefulWidget {
  @override
  State createState() => _FakePageState();
}

class _FakePageState extends State<_FakePage> {
  @override
  Widget build(BuildContext context) => Container();

  /// A passthrough for the [showCameraPermissionDialog] method.
  void showDialog({VoidCallback? onCancelPressed}) {
    final noop = () {};
    permission_handler.showCameraPermissionDialog(
      context,
      onCancelPressed: onCancelPressed ?? noop,
    );
  }
}
