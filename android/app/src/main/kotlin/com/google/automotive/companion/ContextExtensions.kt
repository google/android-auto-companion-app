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

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat
import com.google.automotive.companion.PermissionController.Companion.requiredBackgroundPermissions
import com.google.automotive.companion.PermissionController.Companion.requiredForegroundPermissions

/**
 * Returns `true` if all the [requiredForegroundPermissions] and [requiredBackgroundPermissions] are
 * granted, otherwise returns `false`.
 */
val Context.isBluetoothLePermissionsGranted: Boolean
  get() =
    (requiredForegroundPermissions + requiredBackgroundPermissions).all {
      ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
    }

/** Returns `true` if the camera permission has been granted. */
val Context.isCameraPermissionGranted: Boolean
  get() =
    ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) ==
      PackageManager.PERMISSION_GRANTED

/** Returns `true` if the notification permission has been granted. */
val Context.isNotificationPermissionGranted: Boolean
  get() {
    // Starting in Android 13/T, notification is a runtime permission.
    return if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
      true
    } else {
      ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
        PackageManager.PERMISSION_GRANTED
    }
  }
