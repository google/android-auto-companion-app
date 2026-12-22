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

import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/screens/association_error_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';

import 'association_error_page_test.mocks.dart';

const defaultErrorBodyText = 'defaultError';
const peerRemovedAssociationErrorText = 'peerRemoved';

@GenerateNiceMocks([MockSpec<NavigatorObserver>()])
void main() {
  group('Association error page ', () {
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();
    });

    Future<void> buildPage(
      WidgetTester tester, {
      AssociationError? error,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AssociationErrorPage(error: error),
          localizationsDelegates: [
            AssociationErrorPageStringLocalizations.delegate,
          ],
          locale: Locale('en', 'US'),
          navigatorObservers: [mockObserver],
        ),
      );
    }

    testWidgets('displays error text when no error provided', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(defaultErrorBodyText), findsOneWidget);
    });

    testWidgets('displays error text for unknown AssociationError', (
      tester,
    ) async {
      await buildPage(tester, error: AssociationError.unknown);
      await tester.pumpAndSettle();

      expect(find.text(defaultErrorBodyText), findsOneWidget);
    });

    testWidgets('displays text for peer removed AssociationError', (
      tester,
    ) async {
      await buildPage(tester, error: AssociationError.peerRemovedOnCar);
      await tester.pumpAndSettle();

      expect(find.text(peerRemovedAssociationErrorText), findsOneWidget);
    });
  });
}

class AssociationErrorPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get associationErrorPageBody => defaultErrorBodyText;

  @override
  String get associationPeerRemovedError => peerRemovedAssociationErrorText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(AssociationErrorPageStringLocalizations());

  static final LocalizationsDelegate<StringLocalizations> delegate =
      TestStringLocalizationsDelegate();
}

class TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      AssociationErrorPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
