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
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';

/// An [AlertDialog] that conveys to the user that an action cannot be taken
/// because the phone is not currently connected to the car.
///
/// Use this dialog when an active connection is required to perform a certain
/// action.
///
/// Simple usage:
///
/// ```dart
/// showDialog(
///   context: context,
///   builder: (_) => CarNotConnectedDialog(),
/// );
/// ```
class CarNotConnectedDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);
    return AlertDialog(
      icon: Icon(Icons.bluetooth),
      iconColor: Theme.of(context).primaryColor,
      title: Text(
        strings.carNotConnectedWarningTitle,
        textAlign: TextAlign.center,
      ),
      titlePadding: EdgeInsets.only(
        left: dimensions.dialogHorizontalPadding,
        right: dimensions.dialogHorizontalPadding,
        bottom: dimensions.textSpacing,
      ),
      titleTextStyle: Theme.of(context).textTheme.headlineMedium,
      content: Text(
        strings.carNotConnectedWarningContent,
        textAlign: TextAlign.left,
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: dimensions.dialogHorizontalPadding,
      ),
      contentTextStyle: Theme.of(context).textTheme.bodyMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dimensions.borderRadius),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).primaryColor,
          ),
          onPressed: Navigator.of(context).pop,
          child: Text(strings.alertDialogOkButton),
        ),
      ],
    );
  }
}
