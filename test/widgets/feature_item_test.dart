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

import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/widgets/feature_item.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([MockSpec<OnTapFunction>()])
import 'feature_item_test.mocks.dart';

const defaultTitle = 'Title';
const defaultSubtitle = 'Subtitle';
const featureOnText = 'On';
final defaultIcon = Icon(Icons.account_box, size: 10);
const featureItemRequiresAssociationTitleText = 'require association';

void main() {
  group('Feature Item', () {
    Future<FeatureItem> buildFeatureItem(
      WidgetTester tester, {
      required FeatureItemStatus status,
      required VoidCallback onTap,
    }) async {
      final featureItem = FeatureItem(
        title: defaultTitle,
        subtitle: defaultSubtitle,
        icon: defaultIcon,
        status: status,
        onTap: onTap,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: featureItem,
          localizationsDelegates: [FeatureItemStringLocalizations.delegate],
          locale: Locale('en', 'US'),
        ),
      );
      return featureItem;
    }

    testWidgets('Displays dialog to require association.', (tester) async {
      await buildFeatureItem(
        tester,
        status: FeatureItemStatus.requiresAssociation,
        onTap: () {},
      );
      await tester.pumpAndSettle();

      expect(find.text(defaultSubtitle), findsOneWidget);
      expect(find.text(featureOnText), findsNothing);
    });

    testWidgets('Displays subtitle text if disabled', (tester) async {
      await buildFeatureItem(
        tester,
        status: FeatureItemStatus.disabled,
        onTap: () {},
      );
      await tester.pumpAndSettle();

      expect(find.text(defaultSubtitle), findsOneWidget);
      expect(find.text(featureOnText), findsNothing);
    });

    testWidgets('Displays on text if enabled', (tester) async {
      await buildFeatureItem(
        tester,
        status: FeatureItemStatus.enabled,
        onTap: () {},
      );
      await tester.pumpAndSettle();

      expect(find.text(defaultSubtitle), findsNothing);
      expect(find.text(featureOnText), findsOneWidget);
    });

    testWidgets('Invokes onTap when clicked and disabled', (tester) async {
      final onTapListener = MockOnTapFunction();

      final featureItem = await buildFeatureItem(
        tester,
        status: FeatureItemStatus.disabled,
        onTap: onTapListener.onTap,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byWidget(featureItem));

      verify(onTapListener.onTap());
    });

    testWidgets('Invokes onTap when clicked and enabled', (tester) async {
      final onTapListener = MockOnTapFunction();

      final featureItem = await buildFeatureItem(
        tester,
        status: FeatureItemStatus.enabled,
        onTap: onTapListener.onTap,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byWidget(featureItem));

      verify(onTapListener.onTap());
    });
  });
}

/// A class that can be mocked to verify that its function has been called.
abstract class OnTapFunction {
  void onTap();
}

/// Test localization that loads custom strings just for testing.
class FeatureItemStringLocalizations extends IntlStringLocalizations {
  @override
  String versionNumberLabel(String versionNumber) => versionNumber;

  @override
  String get featureOn => featureOnText;

  @override
  String get featureItemRequiresAssociationTitle =>
      featureItemRequiresAssociationTitleText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(FeatureItemStringLocalizations());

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
      FeatureItemStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
