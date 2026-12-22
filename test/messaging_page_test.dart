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
import 'package:android_auto_companion/screens/messaging_page.dart';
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

import 'messaging_page_test.mocks.dart';

const messagingPageTitleText = 'title';
const messagingPageSubtitleText = 'subtitle1';
const messagingPageExplanation = 'explanations';
const continueButtonText = 'Continue';
const turnOffText = 'Turn Off';
const turnOnText = 'Turn On';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Messaging feature page', () {
    final currentCar = Car('id1', 'carName1');

    late MessagingMethodChannelHandler messagingMethodChannelHandler;
    late MockMethodChannel messagingMockMethodChannel;
    late MockNavigatorObserver mockObserver;

    setUp(() {
      mockObserver = MockNavigatorObserver();

      messagingMockMethodChannel = MockMethodChannel();
      messagingMethodChannelHandler = MessagingMethodChannelHandler()
        ..setMockMethodChannel(messagingMockMethodChannel);
    });

    Future<void> buildPage(
      WidgetTester tester, {
      Car? car,
      bool enabled = true,
    }) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<MessagingMethodChannelHandler>(
              create: (_) => messagingMethodChannelHandler,
            ),
          ],
          child: MaterialApp(
            home: MessagingPage(
              messagingSyncEnabled: enabled,
              carId: currentCar.id,
            ),
            localizationsDelegates: [MessagingPageStringLocalizations.delegate],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('show title and subtitles on messaging feature page', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(messagingPageTitleText), findsOneWidget);
      expect(find.text(messagingPageSubtitleText), findsOneWidget);
      expect(find.text(messagingPageExplanation), findsOneWidget);
    });

    testWidgets('Disable sync calls platform', (tester) async {
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.DISABLE_MESSAGING_SYNC_FEATURE,
          any,
        ),
      ).thenAnswer((_) async => null);

      await buildPage(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(turnOffText));

      verify(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.DISABLE_MESSAGING_SYNC_FEATURE,
          currentCar.id,
        ),
      );
    });

    testWidgets('Re-enable sync calls platform', (tester) async {
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.ENABLE_MESSAGING_SYNC_FEATURE,
          any,
        ),
      ).thenAnswer((_) async => null);
      await buildPage(tester, enabled: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text(turnOnText));

      verify(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.ENABLE_MESSAGING_SYNC_FEATURE,
          currentCar.id,
        ),
      );
    });
  });
}

/// Test localization that loads custom strings just for testing.
class MessagingPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get actionContinue => continueButtonText;

  @override
  String get messagingPageTitle => messagingPageTitleText;

  @override
  String get messagingPageSubtitle => messagingPageSubtitleText;

  @override
  String get messagingFeatureSetupCTA => messagingPageExplanation;

  @override
  String get turnOff => turnOffText;

  @override
  String get turnOn => turnOnText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(MessagingPageStringLocalizations());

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
      MessagingPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
