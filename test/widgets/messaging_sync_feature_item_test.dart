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
import 'package:android_auto_companion/screens/messaging_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/widgets/messaging_sync_feature_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/messaging_sync_constants.dart'
    as messaging_sync_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'messaging_sync_feature_item_test.mocks.dart';

const messagingTitleText = 'Messaging title';
const featureOnText = 'Feature on';
const featureItemRequiresAssociationTitleText = 'require association';

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('Messaging sync test', () {
    final currentCar = Car('id1', 'carName1');
    final otherAssociatedCar = Car('id2', 'carName2');
    final associatedCars = [currentCar, otherAssociatedCar];

    late MessagingMethodChannelHandler messagingMethodChannelHandler;

    late MockMethodChannel messagingMockMethodChannel;
    late MockNavigatorObserver mockObserver;

    void mockMessagingSyncDisabled() {
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          any,
        ),
      ).thenAnswer((_) async => false);
    }

    void mockMessagingSyncEnabled() {
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          any,
        ),
      ).thenAnswer((_) async => true);
    }

    setUp(() {
      mockObserver = MockNavigatorObserver();

      messagingMockMethodChannel = MockMethodChannel();
      messagingMethodChannelHandler = MessagingMethodChannelHandler()
        ..setMockMethodChannel(messagingMockMethodChannel);

      mockMessagingSyncDisabled();

      for (final car in associatedCars) {
        when(
          messagingMockMethodChannel.invokeMethod(
            messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
            car.id,
          ),
        ).thenAnswer((_) async => false);
      }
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
            home: MessagingSyncFeatureItem(currentCar: car),
            theme: ThemeData(
              pageTransitionsTheme: PageTransitionsTheme(
                builders: <TargetPlatform, PageTransitionsBuilder>{
                  TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                },
              ),
            ),
            localizationsDelegates: [
              MessageSyncFeatureItemLocalizations.delegate,
            ],
            locale: Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('show association-required dialog where no car is associated', (
      tester,
    ) async {
      await buildPage(tester, car: null);

      await tester.tap(find.text(messagingTitleText));
      await tester.pumpAndSettle();

      expect(
        find.text(featureItemRequiresAssociationTitleText),
        findsOneWidget,
      );
    });

    testWidgets(
      'navigates to messaging setup page if messaging feature is turned on',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;

        when(
          messagingMockMethodChannel.invokeMethod(
            messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
            currentCar.id,
          ),
        ).thenAnswer((_) async => true);

        await buildPage(tester, car: currentCar);
        await tester.tap(find.text(messagingTitleText));

        await tester.pumpAndSettle();

        verify(mockObserver.didPush(any, any));
        expect(find.byType(MessagingPage), findsOneWidget);
        // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
        // error, which will be checked before `tearDown()`.
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets('navigates to messaging feature intro page if messaging feature is'
        'turned off', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          currentCar.id,
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(messagingTitleText));

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingIntroPage), findsOneWidget);
      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('updates messaging state if next page has turned it on.', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      // Currently off.
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          currentCar.id,
        ),
      ).thenAnswer((_) async => false);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(messagingTitleText));

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingIntroPage), findsOneWidget);

      // Simulate a toggle on of messaging sync.
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          currentCar.id,
        ),
      ).thenAnswer((_) async => true);

      await tester.pageBack();
      await tester.pump();

      await tester.tap(find.text(messagingTitleText));
      await tester.pumpAndSettle();

      // Now verify that click goes to the explanation page.
      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingPage), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('updates messaging state if next page has turned it off.', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      // Currently on.
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          currentCar.id,
        ),
      ).thenAnswer((_) async => true);

      await buildPage(tester, car: currentCar);
      await tester.tap(find.text(messagingTitleText));

      await tester.pumpAndSettle();

      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingPage), findsOneWidget);

      // Simulate a toggle on of messaging sync to off
      when(
        messagingMockMethodChannel.invokeMethod(
          messaging_sync_constants.IS_MESSAGING_SYNC_FEATURE_ENABLED,
          currentCar.id,
        ),
      ).thenAnswer((_) async => false);

      await tester.pageBack();
      await tester.pump();

      await tester.tap(find.text(messagingTitleText));
      await tester.pumpAndSettle();

      // Now verify that click goes to the intro page.
      verify(mockObserver.didPush(any, any));
      expect(find.byType(MessagingIntroPage), findsOneWidget);

      // Clean the variable here to avoid `debugAssertAllFoundationVarsUnset()`
      // error, which will be checked before `tearDown()`.
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('correctly has feature on for all features when turned on', (
      tester,
    ) async {
      mockMessagingSyncEnabled();

      await buildPage(tester, car: currentCar);
      await tester.pumpAndSettle();

      expect(find.text(featureOnText), findsOneWidget);
    });
  });
}

/// Test localization that loads custom strings just for testing.
class MessageSyncFeatureItemLocalizations extends IntlStringLocalizations {
  @override
  String get messagingTitle => messagingTitleText;

  @override
  String get featureOn => featureOnText;

  @override
  String get featureItemRequiresAssociationTitle =>
      featureItemRequiresAssociationTitleText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(MessageSyncFeatureItemLocalizations());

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
      MessageSyncFeatureItemLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
