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

const _verticalPadding = 25.0;
const _horizontalPadding = 16.0;
const _iconPadding = 12.0; // based on 56x56 background and 32x32 icon size
const _backgroundCorner = 8.0;
const _backgroundColor = Color(0xFF32363C);

/// A widget that displays a row explaining a feature to the user.
///
/// When tapped, the [onTap] callback that is passed to this item will be
/// triggered.
///
/// The widget can be one of the three [FeatureItemStatus]:
///  - [FeatureItemStatus.requiresAssociation]: shows a dialog about an
///    association is required to proceed;
///  - [FeatureItemStatus.disabled]: displays the given [subtitle] that should
///    explain what the feature does;
///  - [FeatureItemStatus.enabled]: the displays an indicator that this feature
///    has been turned on.
class FeatureItem extends StatelessWidget {
  final Widget icon;
  final String title;
  final String subtitle;
  final FeatureItemStatus status;
  final VoidCallback? onTap;

  FeatureItem({
    Key? key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: InkWell(
        onTap: () => _onTap(context),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: _verticalPadding,
            horizontal: _horizontalPadding,
          ),
          child: Container(child: _contentRow(context)),
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context) async {
    if (status == FeatureItemStatus.requiresAssociation) {
      await _showRequireAssociationDialog(context);
      return;
    }
    onTap?.call();
  }

  Future<void> _showRequireAssociationDialog(BuildContext context) async {
    final strings = StringLocalizations.of(context);
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(strings.featureItemRequiresAssociationTitle),
          content: Text(strings.featureItemRequiresAssociationContent),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: Text(strings.featureItemRequiresAssociationButtonLabel),
            ),
          ],
        );
      },
    );
  }

  /// The actual contents of the row that displays the icon, title, subtitle and
  /// text indicating if the row is enabled or not.
  Widget _contentRow(BuildContext context) {
    final baseSubtitleStyle = Theme.of(context).textTheme.bodyMedium!;

    TextStyle subtitleStyle;
    switch (status) {
      case FeatureItemStatus.enabled:
        subtitleStyle = baseSubtitleStyle.apply(color: Colors.green[300]);
      case FeatureItemStatus.disabled:
      case FeatureItemStatus.requiresAssociation:
        subtitleStyle = baseSubtitleStyle;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox.square(
          child: Container(
            margin: EdgeInsets.only(right: dimensions.smallIconPadding),
            width: dimensions.featureItemIconSize,
            height: dimensions.featureItemIconSize,
            padding: EdgeInsets.all(_iconPadding),
            decoration: BoxDecoration(
              color: _backgroundColor,
              borderRadius: BorderRadius.all(
                Radius.circular(_backgroundCorner),
              ),
            ),
            child: icon,
          ),
        ),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodyLarge!
                    .apply(color: Theme.of(context).colorScheme.onBackground),
              ),
              Text(
                status == FeatureItemStatus.enabled
                    ? StringLocalizations.of(context).featureOn
                    : subtitle,
                style: subtitleStyle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Possible status of a feature.
enum FeatureItemStatus { requiresAssociation, disabled, enabled }
