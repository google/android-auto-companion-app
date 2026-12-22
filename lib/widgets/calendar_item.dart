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
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:android_auto_companion/calendar_view_data.dart';
import 'package:logging/logging.dart';
import 'package:provider/provider.dart';

const _indicatorTopPadding = 7.0;
const _indicatorSize = 12.0;
const _listTileLeftOffset = -20.0;
const _animatedDuration = Duration(milliseconds: 200);
final _defaultColor = Color(0xFF8AB4F8);

/// A widget of a list of calendar items that is mutually used by both calendar
/// setup page and calendar page.
class CalendarItem extends StatefulWidget {
  final Car car;

  CalendarItem({Key? key, required this.car}) : super(key: key);

  @override
  State createState() => CalendarItemState();
}

@visibleForTesting
class CalendarItemState extends State<CalendarItem> {
  static final _logger = Logger(
    'iPhone.AndroidAuto.TrustedDeviceApp.CalendarItem',
  );

  late CalendarSyncService _calendarSyncService;

  Map<String, List<CalendarViewData>> _accountToCalendars = {};
  var _selectedCalendarIds = <String>[];
  bool _isCalendarEnabled = false;

  @override
  void initState() {
    super.initState();
    _calendarSyncService = Provider.of<CalendarSyncService>(
      context,
      listen: false,
    );
    _load();
  }

  void _load() async {
    try {
      final calendars = await _calendarSyncService.fetchCalendars();
      final enabled = await _calendarSyncService.isCarEnabled(
        carId: widget.car.id,
      );
      final selectedCalendarIds = await _calendarSyncService
          .fetchCalendarIdsToSync(carId: widget.car.id);

      final accountToCalendars = <String, List<CalendarViewData>>{};
      for (final calendar in calendars) {
        final account = calendar.account ?? _strings.calendarSyncDefaultAccount;
        accountToCalendars.putIfAbsent(account, () => []).add(calendar);
      }
      // Make sure the list of calendars are sorted for each account.
      for (final calendars in accountToCalendars.values) {
        calendars.sort((a, b) => a.title.compareTo(b.title));
      }

      setState(() {
        _accountToCalendars = accountToCalendars;
        _selectedCalendarIds = List<String>.from(selectedCalendarIds);
        _isCalendarEnabled = enabled;
      });
    } on PlatformException catch (e) {
      _logger.severe(
        'Failed to retrieve calendars from CalendarSyncService.',
        e,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Do not allow calendars to be changed while fading.
    return IgnorePointer(
      ignoring: !_isCalendarEnabled,
      child: AnimatedOpacity(
        opacity: _isCalendarEnabled ? 1.0 : 0.0,
        duration: _animatedDuration,
        child: _accountList(),
      ),
    );
  }

  /// The list of accounts containing calendars.
  ///
  /// If no calendars are found on the device, displays text to inform the user.
  Widget _accountList() {
    if (_accountToCalendars.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: dimensions.textSpacing),
        child: Text(
          _strings.noCalendarsFound,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
      ),
      shrinkWrap: true,
      children: _calendarsFromAccounts(),
    );
  }

  /// Generate a list of widgets which should be the direct children of the
  /// scrollable ListView.
  List<Widget> _calendarsFromAccounts() {
    final calendarEntries = <Widget>[];
    for (final account in _accountToCalendars.keys) {
      // Add account heading.
      calendarEntries.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(),
            Padding(
              padding: EdgeInsets.symmetric(vertical: dimensions.textSpacing),
              child: Text(
                account,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      );
      final calendars = _accountToCalendars[account] ?? [];
      // Add calendar items under each account.
      calendarEntries.addAll(calendars.map(_calendarItem).toList());
    }
    return calendarEntries;
  }

  /// A row within the list of calendars that displays the calendar's title and
  /// allows to select them for synchronization.
  Widget _calendarItem(CalendarViewData calendar) {
    return SwitchListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 0.0),
      // Using a Transform widget here to offset the space between the leading
      // indicator and the calendar title.
      title: Transform(
        transform: Matrix4.translationValues(_listTileLeftOffset, 0.0, 0.0),
        child: Text(
          calendar.title,
          softWrap: false,
          overflow: TextOverflow.fade,
          style: Theme.of(context).textTheme.bodyLarge!
              .apply(color: Theme.of(context).colorScheme.onBackground),
        ),
      ),
      secondary: Padding(
        padding: EdgeInsets.only(top: _indicatorTopPadding),
        child: _calendarColorIndicator(calendar.color),
      ),
      value: _selectedCalendarIds.contains(calendar.id),
      onChanged: (isSelected) {
        setState(() {
          if (isSelected) {
            _selectedCalendarIds.add(calendar.id);
          } else {
            _selectedCalendarIds.remove(calendar.id);
          }
        });
        _calendarSyncService.storeCalendarIdsToSync(
          _selectedCalendarIds,
          carId: widget.car.id,
        );
      },
    );
  }

  Widget _calendarColorIndicator(Color? color) {
    return Container(
      width: _indicatorSize,
      height: _indicatorSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? _defaultColor,
      ),
    );
  }

  /// Cannot be a final field because localizations can only be accessed after
  /// [initState].
  StringLocalizations get _strings => StringLocalizations.of(context);
}
