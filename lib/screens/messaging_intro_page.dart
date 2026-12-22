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
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/screens/messaging_setup_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

/// Intro page for the Text/MMS messaging feature.
class MessagingIntroPage extends StatelessWidget {
  final Car car;
  final _messagingSyncIntroImage = SvgPicture.asset(
    'assets/images/ill_msgSync.svg',
  );

  MessagingIntroPage({required this.car}) : super();

  void _navigateTo(BuildContext context, Widget widget) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => widget),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return Scaffold(
      appBar: commonAppBar(context),
      body: Container(
        margin: EdgeInsets.fromLTRB(
          dimensions.commonPageHorizontalPadding,
          dimensions.appBarBottomPadding,
          dimensions.commonPageHorizontalPadding,
          dimensions.pageBottomPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.messagingIntroTitle,
              style: Theme.of(context).textTheme.displayMedium,
              textAlign: TextAlign.left,
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: dimensions.textSpacing),
              child: Text(
                strings.messagingIntroSubtitle,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.left,
              ),
            ),
            Divider(color: Theme.of(context).dividerColor),
            Padding(
              padding: EdgeInsets.only(top: dimensions.textSpacing),
              child: Text(
                strings.messagingIntroSubtitleTwo,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.left,
              ),
            ),
            Expanded(child: _messagingSyncIntroImage),
            ElevatedButton(
              style: ButtonStyle(
                minimumSize: MaterialStateProperty.all(
                  Size(dimensions.mainButtonWidth, dimensions.mainButtonHeight),
                ),
                shape: MaterialStateProperty.all(StadiumBorder()),
              ),
              onPressed: () {
                _navigateTo(context, MessagingSetupPage(car: car));
              },
              child: Text(strings.actionContinue),
            ),
          ],
        ),
      ),
    );
  }
}
