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

import android.bluetooth.BluetoothAdapter
import android.content.Context
import android.content.Intent
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.common.truth.Truth.assertThat
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class BluetoothStateChangeReceiverTest {
  private val context = ApplicationProvider.getApplicationContext<Context>()

  private lateinit var bluetoothStateChangeReceiver: BluetoothStateChangeReceiver
  private lateinit var newBluetoothStates: MutableList<BluetoothState>

  @Before
  fun setUp() {
    newBluetoothStates = mutableListOf()

    bluetoothStateChangeReceiver =
      BluetoothStateChangeReceiver() { bluetoothState -> newBluetoothStates.add(bluetoothState) }
  }

  @Test
  fun onReceive_unsupportedState_ignored() {
    val unsupportedStates =
      listOf(
        BluetoothAdapter.STATE_CONNECTED,
        BluetoothAdapter.STATE_CONNECTING,
        BluetoothAdapter.STATE_DISCONNECTED,
        BluetoothAdapter.STATE_DISCONNECTING,
        BluetoothAdapter.STATE_TURNING_OFF,
        BluetoothAdapter.STATE_TURNING_ON,
      )
    for (state in unsupportedStates) {
      bluetoothStateChangeReceiver.onReceive(context, createStateChangedIntent(state))
    }

    assertThat(newBluetoothStates).isEmpty()
  }

  @Test
  fun onReceive_supportedState_receivedCallback() {
    val supportedStates =
      listOf(BluetoothAdapter.STATE_ON, BluetoothAdapter.STATE_OFF, BluetoothAdapter.ERROR)
    for (state in supportedStates) {
      bluetoothStateChangeReceiver.onReceive(context, createStateChangedIntent(state))
    }

    assertThat(newBluetoothStates)
      .containsExactlyElementsIn(
        listOf(BluetoothState.ON, BluetoothState.OFF, BluetoothState.ERROR)
      )
      .inOrder()
  }

  private fun createStateChangedIntent(state: Int) =
    Intent(BluetoothAdapter.ACTION_STATE_CHANGED).apply {
      putExtra(BluetoothAdapter.EXTRA_STATE, state)
    }
}
