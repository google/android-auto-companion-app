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
import 'package:android_auto_companion/screens/feature_reminder_snackbar.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:android_auto_companion/widgets/calendar_item.dart';
import 'package:flutter/material.dart';

/// Page for setting up the calendar sync feature.
///
/// It shows a list of locally available calendars, and allows the user to
/// select one or more that will be synced after enabling this feature.
class CalendarSetupPage extends StatefulWidget {
  final Car car;

  CalendarSetupPage({Key? key, required this.car}) : super(key: key);

  @override
  State createState() => _CalendarSetupPageState();
}

class _CalendarSetupPageState extends State<CalendarSetupPage> {
  late Car _currentCar;

  @override
  void initState() {
    super.initState();
    _currentCar = widget.car;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: commonAppBar(context),
      body: Container(
        margin: EdgeInsets.only(top: dimensions.appBarBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
              ),
              child: Text(
                _strings.calendarSetupTitle,
                style: Theme.of(context).textTheme.displayMedium,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
                vertical: dimensions.textSpacing,
              ),
              child: Text(
                _strings.calendarSetupDescription,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Expanded(child: CalendarItem(car: _currentCar)),
            Divider(),
            Padding(
              padding: EdgeInsets.fromLTRB(
                dimensions.commonPageHorizontalPadding,
                dimensions.textSpacing,
                dimensions.commonPageHorizontalPadding,
                dimensions.pageBottomPadding,
              ),
              child: _continueButton,
            ),
          ],
        ),
      ),
    );
  }

  Widget get _continueButton {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        minimumSize: Size(
          dimensions.mainButtonWidth,
          dimensions.mainButtonHeight,
        ),
        shape: StadiumBorder(),
      ),
      onPressed: () {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(FeatureReminderSnackbar(_strings.calendarSyncSnackbar));
        Navigator.pop(context);
      },
      child: Text(_strings.continueButtonLabel),
    );
  }

  /// Cannot be a final field because localizations can only be accessed after
  /// [initState].
  StringLocalizations get _strings => StringLocalizations.of(context);
}
