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

import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

// Mock strings for testing.
const _openSettingsLabel = 'Open';
const _cancelButtonLabel = 'Cancel';
const _calendarPermissionsAlertDialogContent = 'Calendar Permissions Content';
const _calendarPermissionsAlertDialogTitle = 'Calendar Permissions Title';
const _passcodeAlertDialogContent = 'Passcode Content';
const _passcodeAlertDialogTitle = 'Passcode Title';
const _cameraPermissionAlertDialogTitle = 'Camera Permission Title';
const _cameraPermissionAlertDialogContent = 'Camera Permission Content';
const _showButtonLabel = 'X';

void main() {
  late ConnectionManager connectionManager;

  MultiProvider buildMultiProvider(MaterialApp app) {
    return MultiProvider(
      providers: [
        Provider<ConnectionManager>(create: (_) => connectionManager),
      ],
      child: app,
    );
  }

  setUp(() {
    connectionManager = ConnectionManager();
  });

  group('OpenSettingsAlertDialog tests', () {
    MultiProvider buildAppWithDialog(Widget dialog) {
      return buildMultiProvider(
        MaterialApp(
          home: Material(
            child: Builder(
              builder: (BuildContext context) {
                return Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (BuildContext context) {
                          return dialog;
                        },
                      );
                    },
                    child: const Text(_showButtonLabel),
                  ),
                );
              },
            ),
          ),
          localizationsDelegates: const [
            _OpenSettingsAlertDialogStringLocalizations.delegate,
          ],
          locale: const Locale('en', 'US'),
        ),
      );
    }

    testWidgets('cancel button calls callback', (tester) async {
      var didPressCancel = false;
      var didPressOpen = false;

      final dialog = OpenSettingsAlertDialog(
        title: 'title',
        content: 'content',
        onCancelPressed: () {
          didPressCancel = true;
        },
        onOpenPressed: () {
          didPressOpen = true;
        },
      );

      await tester.pumpWidget(buildAppWithDialog(dialog));
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

      await tester.tap(find.text(_cancelButtonLabel));
      await tester.pumpAndSettle();

      expect(didPressCancel, true);
      expect(didPressOpen, false);
    });

    testWidgets('settings button calls open settings', (tester) async {
      var didPressCancel = false;
      var didPressOpen = false;

      final dialog = OpenSettingsAlertDialog(
        title: 'title',
        content: 'content',
        onCancelPressed: () {
          didPressCancel = true;
        },
        onOpenPressed: () {
          didPressOpen = true;
        },
      );

      await tester.pumpWidget(buildAppWithDialog(dialog));
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

      await tester.tap(find.text(_openSettingsLabel));
      await tester.pumpAndSettle();

      expect(didPressCancel, false);
      expect(didPressOpen, true);
    });
  });

  group('OpenSettingsAlert tests', () {
    MultiProvider buildAppWithButton(Function(BuildContext) onPressed) {
      return buildMultiProvider(
        MaterialApp(
          home: Material(
            child: Builder(
              builder: (BuildContext context) {
                return Center(
                  child: ElevatedButton(
                    onPressed: () => onPressed(context),
                    child: const Text(_showButtonLabel),
                  ),
                );
              },
            ),
          ),
          localizationsDelegates: const [
            _OpenSettingsAlertDialogStringLocalizations.delegate,
          ],
          locale: const Locale('en', 'US'),
        ),
      );
    }

    testWidgets('show dialog about camera permissions', (tester) async {
      await tester.pumpWidget(
        buildAppWithButton((BuildContext context) {
          OpenSettingsAlert.showRequestingPermissionsDialog(
            context: context,
            title: _cameraPermissionAlertDialogTitle,
            content: _cameraPermissionAlertDialogContent,
          );
        }),
      );
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(_cameraPermissionAlertDialogTitle), findsOneWidget);
      expect(find.text(_cameraPermissionAlertDialogContent), findsOneWidget);
    });

    testWidgets('camera permissions dialog notifies onCancelPressed', (
      tester,
    ) async {
      var isCallbackInvoked = false;
      await tester.pumpWidget(
        buildAppWithButton((BuildContext context) {
          OpenSettingsAlert.showRequestingPermissionsDialog(
            context: context,
            title: _cameraPermissionAlertDialogTitle,
            content: _cameraPermissionAlertDialogContent,
            onCancelPressed: () => isCallbackInvoked = true,
          );
        }),
      );
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_cancelButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsNothing);
      expect(isCallbackInvoked, equals(true));
    });

    testWidgets('show dialog about calendar permissions', (tester) async {
      await tester.pumpWidget(
        buildAppWithButton((BuildContext context) {
          OpenSettingsAlert.showRequestingPermissionsDialog(
            context: context,
            title: _calendarPermissionsAlertDialogTitle,
            content: _calendarPermissionsAlertDialogContent,
          );
        }),
      );
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(_calendarPermissionsAlertDialogTitle), findsOneWidget);
      expect(find.text(_calendarPermissionsAlertDialogContent), findsOneWidget);
    });

    testWidgets('show dialog about the unset passcode', (tester) async {
      var didPressCancel = false;

      await tester.pumpWidget(
        buildAppWithButton((BuildContext context) {
          OpenSettingsAlert.showPasscodeAlert(
            context: context,
            onCancelPressed: () {
              didPressCancel = true;
            },
            dismissOnCancel: false,
          );
        }),
      );
      await tester.tap(find.text(_showButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
      expect(find.text(_passcodeAlertDialogTitle), findsOneWidget);
      expect(find.text(_passcodeAlertDialogContent), findsOneWidget);

      await tester.tap(find.text(_cancelButtonLabel));
      await tester.pumpAndSettle();

      expect(didPressCancel, true);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _OpenSettingsAlertDialogStringLocalizations
    extends IntlStringLocalizations {
  @override
  String get openSettingsLabel => _openSettingsLabel;
  @override
  String get cancelButtonLabel => _cancelButtonLabel;
  @override
  String get passcodeAlertDialogContent => _passcodeAlertDialogContent;
  @override
  String get passcodeAlertDialogTitle => _passcodeAlertDialogTitle;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_OpenSettingsAlertDialogStringLocalizations());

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
      _OpenSettingsAlertDialogStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
