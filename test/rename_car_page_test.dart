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

import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/screens/rename_car_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'rename_car_page_test.mocks.dart';
import 'test_utils/util.dart';

const saveButtonText = 'Save';
const saveErrorText = 'Save error';
const renameErrorText = 'Rename error';

const defaultId = 'id';
const defaultCarName = 'carName';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Rename car page', () {
    late ConnectionManager connectionManager;
    late MockNavigatorObserver mockObserver;
    late MockMethodChannel mockMethodChannel;

    final defaultCar = Car(defaultId, defaultCarName);

    setUp(() {
      mockObserver = MockNavigatorObserver();
      mockMethodChannel = MockMethodChannel();

      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      // By default, any renaming will fail.
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.RENAME_CAR,
          any,
        ),
      ).thenAnswer((_) async => false);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        Provider<ConnectionManager>(
          create: (_) => connectionManager,
          child: MaterialApp(
            home: RenameCarPage(car: defaultCar),
            localizationsDelegates: [RenameCarPageStringLocalizations.delegate],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    /// Attempts to find the car name text field and fills it out with the
    /// given [carName].
    Future<void> fillCarNameField(String carName, WidgetTester tester) async {
      await tester.enterText(find.byType(TextFormField), carName);
      await tester.pumpAndSettle();
    }

    /// Taps the "Save" button that will save any entered car names.
    Future<void> tapSaveButton(WidgetTester tester) async {
      await tester.tap(find.text(saveButtonText));
      await tester.pumpAndSettle();
    }

    testWidgets('displays initial car name', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(defaultCarName), findsOneWidget);
    });

    testWidgets('allows car name to be cleared', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(defaultCarName), findsOneWidget);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();

      expect(find.text(defaultCarName), findsNothing);
    });

    testWidgets('saves car name', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final newName = 'newName';
      final expectedCar = Car(defaultId, newName);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.RENAME_CAR,
          carToMap(expectedCar),
        ),
      ).thenAnswer((_) async => true);

      await fillCarNameField(newName, tester);

      await tester.tap(find.text(saveButtonText));

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.RENAME_CAR,
          carToMap(expectedCar),
        ),
      );
    });

    testWidgets('displays snackbar if renaming fails', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final newName = 'newName';
      final expectedCar = Car(defaultId, newName);

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.RENAME_CAR,
          carToMap(expectedCar),
        ),
      ).thenAnswer((_) async => false);

      await fillCarNameField(newName, tester);
      await tapSaveButton(tester);

      expect(find.text(saveErrorText), findsOneWidget);
    });

    testWidgets('displays error if name empty', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final expectedCar = Car(defaultId, '');

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.RENAME_CAR,
          carToMap(expectedCar),
        ),
      ).thenAnswer((_) async => true);

      await fillCarNameField('', tester);
      await tapSaveButton(tester);

      expect(find.text(renameErrorText), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class RenameCarPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get saveButtonLabel => saveButtonText;

  @override
  String get renameErrorLabel => renameErrorText;

  @override
  String get saveNameFailure => saveErrorText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(RenameCarPageStringLocalizations());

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
      RenameCarPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
