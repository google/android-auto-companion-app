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
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/screens/messaging_setup_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/messaging_sync_constants.dart'
    as messaging_sync_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'messaging_setup_page_test.mocks.dart';

const messagingSetupTitleText = 'title';
const messagingSetupSubtitleText = 'subtitle1';
const continueButtonText = 'Continue';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Messaging feature set up page', () {
    final currentCar = Car('id1', 'carName1');

    late MessagingMethodChannelHandler messagingMethodChannelHandler;
    late MockMethodChannel messagingMockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();

      messagingMockMethodChannel = MockMethodChannel();
      messagingMethodChannelHandler = MessagingMethodChannelHandler()
        ..setMockMethodChannel(messagingMockMethodChannel);
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          any,
        ),
      ).thenAnswer((_) async => false);
    });

    Future<void> buildPage(WidgetTester tester, {Car? car}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<MessagingMethodChannelHandler>(
              create: (_) => messagingMethodChannelHandler,
            ),
          ],
          child: MaterialApp(
            home: MessagingSetupPage(car: currentCar),
            localizationsDelegates: [
              MessagingSetupPageStringLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('show title and subtitle on the messaging setup page', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(messagingSetupTitleText), findsOneWidget);
      expect(find.text(messagingSetupSubtitleText), findsOneWidget);
    });

    testWidgets(
      'tapping continue button opens settings page when notification is not '
      'permitted and shows snackbar on success',
      (tester) async {
        messagingMethodChannelHandler.setMockMethodChannel(
          messagingMockMethodChannel,
        );
        when(
          messagingMockMethodChannel.invokeMethod(
            messaging_sync_constants.ENABLE_MESSAGING_SYNC_FEATURE,
            currentCar.id,
          ),
        ).thenAnswer((_) async => null);
        await buildPage(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.text(continueButtonText));
        await messagingMethodChannelHandler.handleMethodCall(
          MethodCall(messaging_sync_constants.ON_MESSAGING_SYNC_ENABLED_ROUTE),
        );
        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        verify(
          messagingMockMethodChannel.invokeMethod(
            messaging_sync_constants.ENABLE_MESSAGING_SYNC_FEATURE,
            currentCar.id,
          ),
        );
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );
  });
}

/// Test localization that loads custom strings just for testing.
class MessagingSetupPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get actionContinue => continueButtonText;

  @override
  String get messagingSetupTitle => messagingSetupTitleText;

  @override
  String get messagingSetupSubtitle => messagingSetupSubtitleText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(MessagingSetupPageStringLocalizations());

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
      MessagingSetupPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
