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

import 'package:android_auto_companion/screens/association_base_state.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';

const _pinLetterSpacing = 8.0;
const _pinVerticalPadding = 12.0;
const _pinHorizontalPadding = 24.0;

// Ensure a ratio of 3:1.
const _spacerTopFlex = 1;
const _spacerBottomFlex = 3;

/// Page that shows the pairing code.
///
/// Pairing code is a 4-digits string showing on both screens of the two
/// connected devices so that user can confirm they are connecting to the right
/// device.
class PairingCodePage extends StatefulWidget {
  final String pairCode;

  PairingCodePage({Key? key, required this.pairCode}) : super(key: key);

  @override
  State createState() => PairingCodePageState();
}

class PairingCodePageState extends AssociationBaseState<PairingCodePage> {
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
        children: [
          Padding(
            padding: EdgeInsets.only(
              right: dimensions.titleHorizontalPadding,
              left: dimensions.titleHorizontalPadding,
              bottom: dimensions.textSpacing,
            ),
            child: Text(
              strings.pairingCodeTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dimensions.pageHorizontalPadding,
            ),
            child: Text(
              strings.pairingCodeExplanation,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          Spacer(flex: _spacerTopFlex),
          Container(
            padding: EdgeInsets.symmetric(
              vertical: _pinVerticalPadding,
              horizontal: _pinHorizontalPadding,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
            ),
            child: Text(
              widget.pairCode,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayLarge!.copyWith(
                color: Theme.of(context).primaryColor,
                letterSpacing: _pinLetterSpacing,
              ),
            ),
          ),
          Spacer(flex: _spacerBottomFlex),
        ],
      ),
    );
  }
}
