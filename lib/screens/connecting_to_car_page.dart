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

import 'dart:async';

import 'package:android_auto_companion/screens/association_base_state.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

const _imageHeight = 200.0;

/// Maximum amount of time to wait for connection to succeed before prompting
/// the user to try again.
@visibleForTesting
const connectionTimeout = Duration(seconds: 8);

/// Page that appears after user picking a car to connect.
///
/// The connection completes under the hood then waits for the pairing code to
/// be generated.
class ConnectingPage extends StatefulWidget {
  @override
  State createState() => ConnectingState();
}

@visibleForTesting
class ConnectingState extends AssociationBaseState<ConnectingPage> {
  Timer? _connectionTimeoutTimer;
  bool _showRetry = false;

  @override
  void initState() {
    super.initState();
    _startConnectionTimeoutTimer();
  }

  @override
  void dispose() {
    super.dispose();
    _connectionTimeoutTimer?.cancel();
  }

  @override
  Widget buildBody(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return Container(
      alignment: Alignment.topCenter,
      padding: EdgeInsets.only(
        top: dimensions.appBarBottomPadding,
        bottom: dimensions.pageBottomPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              right: dimensions.pageHorizontalPadding,
              left: dimensions.pageHorizontalPadding,
              bottom: dimensions.textSpacing,
            ),
            child: Text(
              strings.connectingCarTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              top: dimensions.progressIndicatorTopPadding,
              left: dimensions.progressIndicatorHorizontalPadding,
              right: dimensions.progressIndicatorHorizontalPadding,
              bottom: dimensions.progressIndicatorBottomPadding,
            ),
            child: LinearProgressIndicator(
              valueColor: AlwaysStoppedAnimation(
                Theme.of(context).primaryColor,
              ),
            ),
          ),
          // Using SizedBox here instead of Expanded widget to avoid image
          // shifting when retry items pop up.
          SizedBox(
            width: MediaQuery.of(context).size.width,
            height: _imageHeight,
            child: SvgPicture.asset('assets/images/ill_carSignal.svg'),
          ),
          Spacer(),
          if (_showRetry) ..._retryItems(),
        ],
      ),
    );
  }

  List<Widget> _retryItems() => [
    Text(
      StringLocalizations.of(context).connectionRetryExplanation,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    Padding(
      padding: EdgeInsets.only(top: dimensions.textSpacing),
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).primaryColor,
        ),
        onPressed: clearAssociationAndNavigateToStart,
        child: Text(StringLocalizations.of(context).connectionRetryButton),
      ),
    ),
  ];

  void _startConnectionTimeoutTimer() {
    if (_connectionTimeoutTimer != null) {
      return;
    }

    _connectionTimeoutTimer = Timer(connectionTimeout, () {
      setState(() {
        _showRetry = true;
      });
    });
  }
}
