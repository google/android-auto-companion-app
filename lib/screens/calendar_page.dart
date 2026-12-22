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
import 'package:android_auto_companion/screens/on_off_button.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:android_auto_companion/widgets/calendar_item.dart';
import 'package:flutter/material.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:provider/provider.dart';

const _onOffButtonBottomPadding = 12.0;

/// Page for the calendar sync feature.
///
/// It shows a list of locally available calendars, allows the user to select
/// one or more that will be kept in sync with the head unit when connected.
class CalendarPage extends StatefulWidget {
  final Car car;

  CalendarPage({Key? key, required this.car}) : super(key: key);

  @override
  State createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  bool _isCalendarSyncEnabled = false;
  late CalendarSyncService _calendarSyncService;
  late Car _currentCar;

  @override
  void initState() {
    super.initState();
    _calendarSyncService = Provider.of<CalendarSyncService>(
      context,
      listen: false,
    );
    _currentCar = widget.car;
    _load();
  }

  void _load() async {
    final enabled = await _calendarSyncService.isCarEnabled(
      carId: widget.car.id,
    );

    setState(() {
      _isCalendarSyncEnabled = enabled;
    });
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
                _strings.calendarScreenTitle,
                style: Theme.of(context).textTheme.displayMedium,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
                vertical: dimensions.textSpacing,
              ),
              child: Text(
                _strings.calendarSyncDescription,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: _onOffButtonBottomPadding),
              child: OnOffButton(
                _isCalendarSyncEnabled ? _strings.turnOff : _strings.turnOn,
                onChanged: _updateSyncState,
                value: _isCalendarSyncEnabled,
              ),
            ),
            if (_isCalendarSyncEnabled)
              Expanded(child: CalendarItem(car: _currentCar)),
          ],
        ),
      ),
    );
  }

  void _updateSyncState(bool enable) {
    setState(() {
      _isCalendarSyncEnabled = enable;
    });
    enable
        ? _calendarSyncService.enableCar(carId: widget.car.id)
        : _calendarSyncService.disableCar(carId: widget.car.id);
  }

  /// Cannot be a final field because localizations can only be accessed after
  /// [initState].
  StringLocalizations get _strings => StringLocalizations.of(context);
}
