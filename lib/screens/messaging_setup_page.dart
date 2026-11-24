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
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/screens/feature_reminder_snackbar.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Messaging setup page for introducing the need of Notification access.
class MessagingSetupPage extends StatelessWidget {
  final Car car;
  final _instructionImage = AssetImage(
    'assets/images/img_notificationInstruction.png',
  );

  MessagingSetupPage({required this.car}) : super();

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return Scaffold(
      appBar: commonAppBar(context),
      body: Container(
        margin: EdgeInsets.only(
          top: dimensions.appBarBottomPadding,
          bottom: dimensions.pageBottomPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
              ),
              child: Text(
                strings.messagingSetupTitle,
                style: Theme.of(context).textTheme.displayMedium,
                textAlign: TextAlign.left,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                dimensions.commonPageHorizontalPadding,
                dimensions.textSpacing,
                dimensions.commonPageHorizontalPadding,
                dimensions.pageBottomPadding,
              ),
              child: Text(
                strings.messagingSetupSubtitle,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.left,
              ),
            ),
            Expanded(child: Image(image: _instructionImage)),
            Spacer(),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
              ),
              child: ElevatedButton(
                style: ButtonStyle(
                  minimumSize: MaterialStateProperty.all(
                    Size(
                      dimensions.mainButtonWidth,
                      dimensions.mainButtonHeight,
                    ),
                  ),
                  shape: MaterialStateProperty.all(StadiumBorder()),
                ),
                onPressed: () {
                  final onSuccess = () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      FeatureReminderSnackbar(strings.messageSyncSnackbar),
                    );
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  };
                  Provider.of<MessagingMethodChannelHandler>(
                    context,
                    listen: false,
                  ).enableMessagingSync(car.id, onSuccess, null);
                },
                child: Text(strings.actionContinue),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
