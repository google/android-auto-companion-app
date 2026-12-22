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

package com.google.android.libraries.car.calendarsync.flutter

import android.content.ComponentName
import android.content.Context
import android.content.ServiceConnection
import android.os.IBinder
import com.google.automotive.companion.FeatureManagerServiceHelper.createServiceIntent
import com.google.android.libraries.car.calendarsync.feature.CompanionFeature
import com.google.android.libraries.car.connectionservice.FeatureManagerServiceBinder
import com.google.common.util.concurrent.ListenableFuture
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.guava.future

/**
 * Interface to obtain a [CompanionFeature].
 *
 * TODO Move this to connectionservice.
 */
interface CompanionFeatureProvider {
  /** Get a CompanionFeature by its type. */
  fun <F : CompanionFeature> getCompanionFeature(type: Class<F>): F

  /** Close the connection to the phone sync service. */
  fun close()

  /**
   * Factory to create a [CompanionFeatureProvider] asynchronously.
   *
   * This implementation binds and waits for the service to connect before the suspend function is
   * resumed.
   */
  class CompanionFeatureProviderFactory
  @JvmOverloads
  constructor(
    private val context: Context,
    private val coroutineScope: CoroutineScope = MainScope(),
  ) {

    /** Asynchronously creates the [CompanionFeatureProvider]. */
    suspend fun create(): CompanionFeatureProvider = suspendCoroutine { continuation ->
      val serviceConnection: ServiceConnection =
        object : ServiceConnection {
          override fun onServiceConnected(name: ComponentName, service: IBinder) {
            continuation.resume(createFeatureManagerProvider(service, this))
          }

          private fun createFeatureManagerProvider(
            service: IBinder,
            connection: ServiceConnection,
          ): CompanionFeatureProvider {
            return object : CompanionFeatureProvider {
              @Suppress("UNCHECKED_CAST")
              override fun <F : CompanionFeature> getCompanionFeature(type: Class<F>): F {
                return (service as FeatureManagerServiceBinder).getService().getFeatureManager(type)
                  as F
              }

              override fun close() {
                if (service.isBinderAlive) {
                  context.unbindService(connection)
                }
              }
            }
          }

          override fun onServiceDisconnected(name: ComponentName) {
            // No-op.
          }
        }

      context.bindService(createServiceIntent(context), serviceConnection, Context.BIND_AUTO_CREATE)
    }

    /** Overload of [create] that returns a ListenableFuture for use from Java. */
    fun createAsync(): ListenableFuture<CompanionFeatureProvider> = coroutineScope.future {
      create()
    }
  }
}
