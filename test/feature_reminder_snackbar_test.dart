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

import 'package:android_auto_companion/screens/feature_reminder_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Mock strings for testing.
const _snackbarButton = 'Press';
const _snackbarText = 'Text';

class SnackbarWrapper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        ScaffoldMessenger.of(context)
            .showSnackBar(FeatureReminderSnackbar(_snackbarText));
      },
      child: Text(_snackbarButton),
    );
  }
}

void main() {
  Future<void> _buildSnackbar(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SnackbarWrapper())),
    );
  }

  group('Feature reminder snackbar tests', () {
    testWidgets('snackbar contains a text', (tester) async {
      await _buildSnackbar(tester);
      await tester.tap(find.text(_snackbarButton));
      await tester.pumpAndSettle();

      expect(find.text(_snackbarText), findsOneWidget);
    });
  });
}
