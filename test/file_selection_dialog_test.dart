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
import 'package:android_auto_companion/logging_manager.dart';
import 'package:android_auto_companion/screens/file_selection_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/logging_constants.dart'
    as logging_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'file_selection_dialog_test.mocks.dart';

const firstItemText = 'First';
const secondItemText = 'Second';
const thirdItemText = 'Third';
const fourthItemText = 'Fourth';

@GenerateNiceMocks([MockSpec<MethodChannel>()])
void main() {
  group('Find file selection dialog tests', () {
    final itemLabels = [firstItemText, secondItemText, thirdItemText];

    late TextItemsProvider mockItemsProvider;
    late ConnectionManager connectionManager;
    late LoggingManager loggingManager;
    late MockMethodChannel mockMethodChannel;
    late MockMethodChannel mockLoggingMethodChannel;

    setUp(() {
      mockItemsProvider = TextItemsProvider(itemLabels);

      mockMethodChannel = MockMethodChannel();
      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      mockLoggingMethodChannel = MockMethodChannel();
      loggingManager = LoggingManager()
        ..setMockMethodChannel(mockLoggingMethodChannel);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<LoggingManager>(create: (_) => loggingManager),
          ],
          child: MaterialApp(
            home: Material(child: FileItemList(mockItemsProvider.items)),
          ),
        ),
      );
    }

    testWidgets('Items provider returns selected item labels', (tester) async {
      // Nothing selected on start.
      expect(countSelectedItems(mockItemsProvider.items), 0);

      // Toggle each items and verify the selected labels.
      for (var index = 0; index < mockItemsProvider.items.length; index++) {
        final item = mockItemsProvider.items[index];
        item.isSelected = true;
        final selectedLabels = mockItemsProvider.getSelectedLabels();

        expect(countSelectedItems(mockItemsProvider.items), 1);
        expect(selectedLabels.length, 1);
        expect(selectedLabels[0], itemLabels[index]);

        item.isSelected = false;
      }

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Displays the provided items', (tester) async {
      await buildPage(tester);

      final numItems = mockItemsProvider.items.length;
      expect(find.byType(Checkbox), findsNWidgets(numItems));
      for (final label in itemLabels) {
        expect(find.text(label), findsOneWidget);
      }

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Checkbox toggles items selected', (tester) async {
      await buildPage(tester);

      final items = mockItemsProvider.items;
      for (final item in items) {
        expect(item.isSelected, false);
      }

      final checkboxFinder = find.byType(Checkbox).evaluate();
      expect(checkboxFinder.length, items.length);

      // Toggle each checkbox and verify the selection state.
      for (var index = 0; index < items.length; index++) {
        await tester.tap(find.byType(Checkbox).at(index));
        await tester.pump();
        expect(items[index].isSelected, true);
        expect(countSelectedItems(items), 1);

        await tester.tap(find.byType(Checkbox).at(index));
        await tester.pump();
        expect(items[index].isSelected, false);
        expect(countSelectedItems(items), 0);
      }

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Display new items if log files are updated', (tester) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      final updatedItemLabels = [
        firstItemText,
        secondItemText,
        thirdItemText,
        fourthItemText,
      ];
      when(
        mockLoggingMethodChannel.invokeListMethod(
          logging_constants.GET_LOG_FILE_NAMES,
        ),
      ).thenAnswer((_) async => updatedItemLabels);

      final fileNamesState = tester.state<FileItemsState>(
        find.byType(FileItemList),
      );
      fileNamesState.onLogFilesUpdated();
      await tester.pumpAndSettle();

      verify(
        mockLoggingMethodChannel.invokeListMethod(
          logging_constants.GET_LOG_FILE_NAMES,
        ),
      );
      final numItems = updatedItemLabels.length;
      expect(find.byType(Checkbox), findsNWidgets(numItems));
      for (final label in updatedItemLabels) {
        expect(find.text(label), findsOneWidget);
      }
    });
  });
}

int countSelectedItems(items) {
  var count = 0;
  for (final item in items) {
    if (item.isSelected) {
      count += 1;
    }
  }
  return count;
}
