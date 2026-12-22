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

package com.google.automotive.companion

import android.Manifest.permission.ACCESS_BACKGROUND_LOCATION
import android.Manifest.permission.ACCESS_FINE_LOCATION
import android.Manifest.permission.BLUETOOTH_CONNECT
import android.Manifest.permission.BLUETOOTH_SCAN
import android.os.Build
import android.util.Log

/** Map of permission name to its granted status. */
typealias RequestPermissionsListener = (Map<String, Boolean>) -> Unit

/** Manages the permissions needed for each API level. */
interface PermissionController {
  /**
   * Requests [permissions].
   *
   * Grant result is notified via [resultListener].
   */
  fun requestPermissions(permissions: List<String>, resultListener: RequestPermissionsListener)

  companion object {
    private const val TAG = "PermissionController"

    /** Required platform foreground runtime permissions based on current API level. */
    val requiredForegroundPermissions: List<String> =
      if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
        Log.i(TAG, "Build is before S. Requesting location permission.")
        listOf(ACCESS_FINE_LOCATION)
      } else {
        Log.i(TAG, "Build is S or later. Requesting bluetooth connect/scan permission.")
        listOf(BLUETOOTH_CONNECT, BLUETOOTH_SCAN)
      }

    /** Required platform background runtime permissions based on current API level. */
    val requiredBackgroundPermissions: List<String> =
      if (
        Build.VERSION.SDK_INT == Build.VERSION_CODES.Q ||
          Build.VERSION.SDK_INT == Build.VERSION_CODES.R
      ) {
        listOf(ACCESS_BACKGROUND_LOCATION)
      } else {
        // Background permissions are no longer needed for Android 30+.
        emptyList()
      }
  }
}
