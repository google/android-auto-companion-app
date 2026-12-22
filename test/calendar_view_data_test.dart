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

import 'dart:ui';

import 'package:android_auto_companion/calendar_view_data.dart';
import 'package:test/test.dart';

void main() {
  final calendarId = 'calendarId';
  final calendarTitle = 'someones calendar';
  final calendarColor = 0xCAFEBABE;
  final calendarAccount = 'the account';

  group(CalendarViewData, () {
    test('toJson', () {
      final expectedJson = {
        'id': calendarId,
        'title': calendarTitle,
        'color': calendarColor,
        'account': calendarAccount,
      };

      final calendarViewData = CalendarViewData(
        calendarId,
        calendarTitle,
        Color(calendarColor),
        calendarAccount,
      );
      expect(calendarViewData.toJson(), expectedJson);
    });

    test('fromJson', () {
      final calendarViewData = CalendarViewData.fromJson({
        'id': calendarId,
        'title': calendarTitle,
      });
      expect(calendarViewData.title, calendarTitle);
      expect(calendarViewData.id, calendarId);
      expect(calendarViewData.isSelected, false);
    });

    test('fromJsonComplete', () {
      final calendarViewData = CalendarViewData.fromJson({
        'id': calendarId,
        'title': calendarTitle,
        'color': calendarColor,
        'account': calendarAccount,
      });
      expect(calendarViewData.title, calendarTitle);
      expect(calendarViewData.id, calendarId);
      expect(calendarViewData.isSelected, false);
      expect(calendarViewData.color?.value, calendarColor);
      expect(calendarViewData.account, calendarAccount);
    });
  });
}
