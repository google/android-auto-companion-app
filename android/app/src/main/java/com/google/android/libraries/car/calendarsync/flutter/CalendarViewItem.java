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

import android.graphics.Color;
import androidx.annotation.Nullable;
import org.json.JSONException;
import org.json.JSONObject;

/** A view item to be used to show a list of checkboxes and select calendars to sync with. */
final class CalendarViewItem {
  private final String id;
  private final String title;
  @Nullable private final Color color;
  private final String account;

  CalendarViewItem(String id, String title, @Nullable Color color, String account) {
    this.id = id;
    this.title = title;
    this.color = color;
    this.account = account;
  }

  JSONObject toJson() {
    JSONObject jsonObject = new JSONObject();
    try {
      jsonObject.put("id", id);
      jsonObject.put("title", title);
      if (color != null) {
        jsonObject.put("color", color.toArgb());
      }
      jsonObject.put("account", account);
      return jsonObject;
    } catch (JSONException e) {
      throw new RuntimeException(e);
    }
  }

  public String getId() {
    return id;
  }

  public String getTitle() {
    return title;
  }

  @Nullable
  public Color getColor() {
    return color;
  }

  public String getAccount() {
    return account;
  }
}
