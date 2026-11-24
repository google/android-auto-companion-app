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

import android.Manifest.permission
import android.content.Context
import android.content.Intent
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.rule.GrantPermissionRule
import com.google.common.truth.Truth.assertThat
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.shadow.api.Shadow
import org.robolectric.shadows.ShadowContextWrapper

@RunWith(AndroidJUnit4::class)
class StartDiscoveryBroadcastReceiverTest {
  private val context = ApplicationProvider.getApplicationContext<Context>()
  @get:Rule
  val grantPermissionRule =
    GrantPermissionRule.grant(
      permission.ACCESS_BACKGROUND_LOCATION,
      permission.ACCESS_FINE_LOCATION,
      permission.CAMERA,
      permission.BLUETOOTH_CONNECT,
      permission.BLUETOOTH_SCAN,
    )

  private lateinit var startDiscoveryBroadcastReceiver: StartDiscoveryBroadcastReceiver

  @Before
  fun setUp() {
    startDiscoveryBroadcastReceiver = StartDiscoveryBroadcastReceiver()
  }

  @Test
  fun startScan_startService() {
    val shadowContextWrapper = Shadow.extract<ShadowContextWrapper>(context)
    startDiscoveryBroadcastReceiver.startScan(context)

    assertThat(shadowContextWrapper.nextStartedService.toString())
      .isEqualTo(ConnectedDeviceService.createIntent(context).toString())
  }

  @Test
  fun onReceive_ignoreEmptyIntent() {
    val shadowContextWrapper = Shadow.extract<ShadowContextWrapper>(context)
    val intent = Intent()
    startDiscoveryBroadcastReceiver.onReceive(context, intent)

    assertThat(shadowContextWrapper.nextStartedService).isNull()
  }

  @Test
  fun onReceive_ignoreIntentWithWrongAction() {
    val shadowContextWrapper = Shadow.extract<ShadowContextWrapper>(context)
    val intent = Intent(Intent.ACTION_VIEW)
    startDiscoveryBroadcastReceiver.onReceive(context, intent)

    assertThat(shadowContextWrapper.nextStartedService).isNull()
  }
}
