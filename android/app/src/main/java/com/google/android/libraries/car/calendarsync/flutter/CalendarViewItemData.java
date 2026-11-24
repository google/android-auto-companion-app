/*
 * Copyright 2026 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package com.google.android.libraries.car.calendarsync.flutter;

import android.annotation.SuppressLint;
import android.content.ContentResolver;
import android.database.Cursor;
import android.graphics.Color;
import android.provider.CalendarContract.Calendars;
import com.google.common.collect.ImmutableList;

/** Provides a getter to fetch calendar view items */
class CalendarViewItemData {

  private final ContentResolver contentResolver;

  CalendarViewItemData(ContentResolver contentResolver) {
    this.contentResolver = contentResolver;
  }

  /** Returns a list of calendars with their IDs */
  ImmutableList<CalendarViewItem> getCalendarViewItems() {
    ImmutableList.Builder<CalendarViewItem> calendarViewItems = new ImmutableList.Builder<>();
    try (@SuppressLint("MissingPermission")
        Cursor cursor =
            contentResolver.query(
                Calendars.CONTENT_URI,
                new String[] {
                  Calendars._ID,
                  Calendars.CALENDAR_DISPLAY_NAME,
                  Calendars.CALENDAR_COLOR,
                  Calendars.ACCOUNT_NAME
                },
                Calendars.SYNC_EVENTS + " = 1",
                null,
                null)) {
      if (cursor == null || cursor.getCount() <= 0) {
        return calendarViewItems.build();
      }
      while (cursor.moveToNext()) {
        long id = cursor.getLong(cursor.getColumnIndexOrThrow(Calendars._ID));
        String title =
            cursor.getString(cursor.getColumnIndexOrThrow(Calendars.CALENDAR_DISPLAY_NAME));
        Color color = null;
        if (!cursor.isNull(cursor.getColumnIndexOrThrow(Calendars.CALENDAR_COLOR))) {
          color =
              Color.valueOf(cursor.getInt(cursor.getColumnIndexOrThrow(Calendars.CALENDAR_COLOR)));
        }
        String account = cursor.getString(cursor.getColumnIndexOrThrow(Calendars.ACCOUNT_NAME));
        calendarViewItems.add(new CalendarViewItem(String.valueOf(id), title, color, account));
      }
    }
    return calendarViewItems.build();
  }
}
