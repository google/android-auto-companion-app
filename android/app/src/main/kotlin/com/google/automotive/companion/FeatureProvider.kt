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

import android.content.Context
import androidx.lifecycle.LifecycleOwner
import com.google.android.libraries.car.calendarsync.feature.CalendarSyncManagerV2
import com.google.android.libraries.car.communication.messagingsync.MessagingSyncManager
import com.google.android.libraries.car.trustagent.FeatureManager
import com.google.android.libraries.car.trusteddevice.TrustedDeviceManager

/** Holds method common to creating [FeatureManager]s. */
internal object FeatureProvider {
  /** Creates and returns [FeatureManager]s that are common to the application. */
  internal fun createFeatures(
    context: Context,
    lifecycleOwner: LifecycleOwner,
  ): List<FeatureManager> =
    (listOf<FeatureManager>(
        // Since the feature managers are stored in a list, it's critical to keep
        // TrustedDeviceManager first so it can send unlock token as first message when a car
        // connects.
        TrustedDeviceManager(context),
        CalendarSyncManagerV2(context),
        MessagingSyncManager(context, lifecycleOwner),
      )
    )
}
