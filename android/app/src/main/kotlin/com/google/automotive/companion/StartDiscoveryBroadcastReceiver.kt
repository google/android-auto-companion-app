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

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.annotation.VisibleForTesting

/** Receives broadcast to start BLE scanning. */
class StartDiscoveryBroadcastReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context?, intent: Intent?) {
    if (intent?.action == null || intent.action !== Intent.ACTION_BOOT_COMPLETED) {
      Log.i(TAG, "Received non-boot-completed action. Ignored.")
      return
    }
    if (context == null) {
      Log.i(TAG, "Context is null when receive broadcast")
      return
    }
    Log.i(TAG, "Received $intent")

    startScan(context)
  }

  @VisibleForTesting
  internal fun startScan(context: Context) {
    // Missing permission will prevent the service from starting.
    if (context.isBluetoothLePermissionsGranted) {
      context.startService(ConnectedDeviceService.createIntent(context))
    } else {
      Log.e(TAG, "Required permissions not granted. Cannot start service.")
    }
  }

  companion object {
    private const val TAG = "StartDiscovery"
  }
}
