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

import 'package:android_auto_companion/screens/car_not_connected_dialog.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Mock strings for testing.
const _carNotConnectedWarningTitle = 'Title';
const _carNotConnectedWarningContent = 'Content';

void main() {
  Future<void> _buildDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CarNotConnectedDialog(),
        localizationsDelegates: const [
          _CarNotConnectedDialogStringLocalizations.delegate,
        ],
        locale: const Locale('en', 'US'),
      ),
    );
  }

  group('CarNotConnectedDialog tests', () {
    testWidgets('dialog contains an icon, a title and an explanation', (
      tester,
    ) async {
      await _buildDialog(tester);
      await tester.pumpAndSettle();

      expect(find.byType(Icon), findsOneWidget);
      expect(find.text(_carNotConnectedWarningTitle), findsOneWidget);
      expect(find.text(_carNotConnectedWarningContent), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class _CarNotConnectedDialogStringLocalizations
    extends IntlStringLocalizations {
  @override
  String get carNotConnectedWarningTitle => _carNotConnectedWarningTitle;
  @override
  String get carNotConnectedWarningContent => _carNotConnectedWarningContent;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_CarNotConnectedDialogStringLocalizations());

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
      _CarNotConnectedDialogStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
