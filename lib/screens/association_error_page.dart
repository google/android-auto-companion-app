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

import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';

/// A generic page for indicating that an error has occurred during association
/// and the user needs to retry.
class AssociationErrorPage extends StatelessWidget {
  final AssociationError error;

  AssociationErrorPage({AssociationError? error})
    : error = error ?? AssociationError.unknown;

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return Scaffold(
      appBar: commonAppBar(
        context,
        onBackPressed: () => _navigateBackToRoot(context),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: dimensions.appBarBottomPadding,
              right: dimensions.titleHorizontalPadding,
              left: dimensions.titleHorizontalPadding,
              bottom: dimensions.textSpacing,
            ),
            child: Text(
              strings.associationErrorPageTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dimensions.pageHorizontalPadding,
            ),
            child: Text(
              _associationErrorBodyText(context),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          Spacer(),
          Padding(
            padding: EdgeInsets.only(
              right: dimensions.pageHorizontalPadding,
              left: dimensions.pageHorizontalPadding,
              bottom: dimensions.pageBottomPadding,
            ),
            child: ButtonTheme(
              height: dimensions.actionButtonHeight,
              minWidth: dimensions.actionButtonWidth,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.background,
                  backgroundColor: Theme.of(context).primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      dimensions.actionButtonRadius,
                    ),
                  ),
                ),
                onPressed: () => _navigateBackToRoot(context),
                child: Text(strings.associationErrorPageConfirmButton),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _associationErrorBodyText(BuildContext context) {
    final strings = StringLocalizations.of(context);

    switch (error) {
      case AssociationError.peerRemovedOnCar:
        return strings.associationPeerRemovedError;
      default:
        return strings.associationErrorPageBody;
    }
  }

  void _navigateBackToRoot(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
