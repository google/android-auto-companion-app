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
import 'package:android_auto_companion/screens/messaging_intro_page.dart';
import 'package:android_auto_companion/screens/messaging_setup_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'messaging_intro_page_test.mocks.dart';

const messagingIntroTitleText = 'title';
const messagingIntroSubtitlePart1 = 'subtitle1';
const messagingIntroSubtitlePart2 = 'subtitle2';
const continueButtonText = 'Continue';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Messaging intro page', () {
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

    Future<void> buildPage(WidgetTester tester, {Car? car}) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<MessagingMethodChannelHandler>(
              create: (_) => messagingMethodChannelHandler,
            ),
          ],
          child: MaterialApp(
            home: MessagingIntroPage(car: currentCar),
            localizationsDelegates: [
              MessagingIntroPageStringLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('show title and subtitles on messaging intro page', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.text(messagingIntroTitleText), findsOneWidget);
      expect(find.text(messagingIntroSubtitlePart1), findsOneWidget);
      expect(find.text(messagingIntroSubtitlePart2), findsOneWidget);
    });

    testWidgets('clicking continue navigates to setup page', (tester) async {
      await buildPage(tester);
      await tester.tap(find.text(continueButtonText));
      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingSetupPage), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class MessagingIntroPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get actionContinue => continueButtonText;

  @override
  String get messagingIntroTitle => messagingIntroTitleText;

  @override
  String get messagingIntroSubtitle => messagingIntroSubtitlePart1;

  @override
  String get messagingIntroSubtitleTwo => messagingIntroSubtitlePart2;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(MessagingIntroPageStringLocalizations());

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
      MessagingIntroPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
