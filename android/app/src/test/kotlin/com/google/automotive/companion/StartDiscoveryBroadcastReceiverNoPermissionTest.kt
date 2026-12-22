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
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.common.truth.Truth.assertThat
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.shadow.api.Shadow
import org.robolectric.shadows.ShadowContextWrapper

@RunWith(AndroidJUnit4::class)
class StartDiscoveryBroadcastReceiverNoPermissionTest {
  private val context = ApplicationProvider.getApplicationContext<Context>()

  private lateinit var startDiscoveryBroadcastReceiver: StartDiscoveryBroadcastReceiver

  @Before
  fun setUp() {
    startDiscoveryBroadcastReceiver = StartDiscoveryBroadcastReceiver()
  }

  @Test
  fun startScan_noPermission_doNotStartService() {
    // Test that grants the permission is in [StartDiscoveryBroadcastReceiverTestWithPermission].
    val shadowContextWrapper = Shadow.extract<ShadowContextWrapper>(context)
    startDiscoveryBroadcastReceiver.startScan(context)

    assertThat(shadowContextWrapper.nextStartedService).isNull()
  }
}
