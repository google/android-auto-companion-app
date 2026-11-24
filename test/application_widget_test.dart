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

import 'package:android_auto_companion/application_widget.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'application_widget_test.mocks.dart';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Application widget tests', () {
    late ConnectionManager connectionManager;
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockMethodChannel = MockMethodChannel();
      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);

      mockObserver = MockNavigatorObserver();
    });

    Future<void> buildPage(WidgetTester tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        Provider<ConnectionManager>(
          create: (_) => connectionManager,
          child: MaterialApp(
            home: ApplicationWidget(
              homeWidget: TestHomePage(),
              navigationKey: key,
            ),
            routes: {'/looking': (_) => TestPage()},
            navigatorKey: key,
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('Navigate to test page if new OOB data available.', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_NEW_OOB_DATA_AVAILABLE,
        ),
      ).thenAnswer((_) async => true);
      await buildPage(tester);

      final pageState = tester.state<ApplicationWidgetState>(
        find.byType(ApplicationWidget),
      );
      pageState.didChangeAppLifecycleState(AppLifecycleState.resumed);

      // Using pumpAndSettle since `didChangeAppLifecycleState` is async.
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(TestPage), findsOneWidget);
    });

    testWidgets('Do not navigate to test page if OOB data not available.', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_NEW_OOB_DATA_AVAILABLE,
        ),
      ).thenAnswer((_) async => false);
      await buildPage(tester);

      final pageState = tester.state<ApplicationWidgetState>(
        find.byType(ApplicationWidget),
      );
      pageState.didChangeAppLifecycleState(AppLifecycleState.resumed);

      // Using pumpAndSettle since `didChangeAppLifecycleState` is async.
      await tester.pumpAndSettle();

      expect(find.byType(TestPage), findsNothing);
    });

    testWidgets(
      'Do not navigate to test page if new OOB data available but state '
      'is not resume.',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            connected_device_constants.IS_NEW_OOB_DATA_AVAILABLE,
          ),
        ).thenAnswer((_) async => true);
        await buildPage(tester);

        final pageState = tester.state<ApplicationWidgetState>(
          find.byType(ApplicationWidget),
        );
        pageState.didChangeAppLifecycleState(AppLifecycleState.paused);

        // Using pumpAndSettle since `didChangeAppLifecycleState` is async.
        await tester.pumpAndSettle();

        expect(find.byType(TestPage), findsNothing);
      },
    );
  });
}

class TestPage extends StatelessWidget {
  TestPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(child: Text('testPage'));
  }
}

class TestHomePage extends StatelessWidget {
  TestHomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(child: Text('testHomePage'));
  }
}
