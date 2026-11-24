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

import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/screens/on_off_button.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Main messaging page which controls turning on/off the feature.
class MessagingPage extends StatefulWidget {
  final bool messagingSyncEnabled;
  final String carId;

  MessagingPage({
    Key? key,
    required this.messagingSyncEnabled,
    required this.carId,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() =>
      _MessagingSettingState(messagingSyncEnabled);
}

class _MessagingSettingState extends State<MessagingPage> {
  late MessagingMethodChannelHandler _channelHandler;
  bool _messagingSyncEnabled = false;

  _MessagingSettingState(bool messagingSyncEnabled) {
    _messagingSyncEnabled = messagingSyncEnabled;
  }

  @override
  void initState() {
    super.initState();
    _channelHandler = Provider.of<MessagingMethodChannelHandler>(
      context,
      listen: false,
    );
  }

  void _updateSyncState(bool isEnabled) {
    setState(() {
      _messagingSyncEnabled = isEnabled;
    });
    _channelHandler.setMessagingEnabled(widget.carId, _messagingSyncEnabled);
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);
    return Scaffold(
      appBar: commonAppBar(context),
      body: SingleChildScrollView(
        child: Container(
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
                  strings.messagingPageTitle,
                  style: Theme.of(context).textTheme.displaySmall,
                  textAlign: TextAlign.left,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  top: dimensions.textSpacing,
                  left: dimensions.commonPageHorizontalPadding,
                  right: dimensions.commonPageHorizontalPadding,
                ),
                child: Text(
                  strings.messagingPageSubtitle,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: dimensions.featurePageTopPadding,
                ),
                child: OnOffButton(
                  _messagingSyncEnabled ? strings.turnOff : strings.turnOn,
                  value: _messagingSyncEnabled,
                  onChanged: _updateSyncState,
                ),
              ),
              Visibility(
                visible: _messagingSyncEnabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Divider(color: Theme.of(context).dividerColor),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: dimensions.commonPageHorizontalPadding,
                        vertical: dimensions.textSpacing,
                      ),
                      child: Text(
                        strings.messagingFeatureSetupCTA,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.left,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
