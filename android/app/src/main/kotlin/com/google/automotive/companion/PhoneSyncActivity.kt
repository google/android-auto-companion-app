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

import android.app.AlertDialog
import android.app.Dialog
import android.content.DialogInterface
import android.content.Intent
import android.content.pm.PackageManager.PERMISSION_GRANTED
import android.net.Uri
import android.os.Bundle
import android.util.Log
import androidx.activity.result.ActivityResult
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts.RequestMultiplePermissions
import androidx.activity.result.contract.ActivityResultContracts.StartIntentSenderForResult
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

import androidx.fragment.app.DialogFragment
import io.flutter.plugins.GeneratedPluginRegistrant

/** Main activity for adding a trusted device. */
class PhoneSyncActivity : FlutterFragmentActivity(), PermissionController {
  private lateinit var methodChannel: ConnectedDeviceMethodChannel
  private lateinit var trustedDeviceMethodChannel: TrustedDeviceMethodChannel
  private lateinit var messageSyncMethodChannel: MessagingSyncMethodChannel

  private var intentUri: Uri? = null
  // This var should only be set by the parameter of [requestPermissions].
  private var requestPermissionResultListener: RequestPermissionsListener? = null

  // Permissions necessary to use Companion Device APIs.
  private val foregroundPermissions = PermissionController.requiredForegroundPermissions
  private val backgroundPermissions = PermissionController.requiredBackgroundPermissions
  private val selectDeviceLauncher: ActivityResultLauncher<IntentSenderRequest> =
    registerForActivityResult(StartIntentSenderForResult()) { result: ActivityResult ->
      Log.i(TAG, "Received result for selectDeviceLauncher: ${result.data}")
      handleSelectDeviceRequest(result.resultCode, result.data)
    }

  private val connectedDeviceManagerCallback = ConnectedDeviceMethodChannel.Callback {
    selectDeviceLauncher.launch(IntentSenderRequest.Builder(it).build())
  }

  private val requestPermissionLauncher: ActivityResultLauncher<Array<String>> =
    registerForActivityResult(RequestMultiplePermissions()) { permissions: Map<String, Boolean> ->
      requestPermissionResultListener?.invoke(permissions)
    }

  override fun requestPermissions(
    permissions: List<String>,
    resultListener: RequestPermissionsListener,
  ) {
    requestPermissionResultListener = resultListener
    requestPermissionLauncher.launch(permissions.toTypedArray())
  }

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    if (!foregroundPermissions.areGranted) {
      Log.i(TAG, "onCreate: requesting permissions")
      // Apps targeting API level 30 must have foreground permission before requesting background.
      // No need to show rationale dialog, which is only required for background permissions.
      requestPermissions(foregroundPermissions, ::maybeRequestBackgroundPermissions)
    }
    // Check if background permissions are granted each time the app is started.
    if (foregroundPermissions.areGranted && !backgroundPermissions.areGranted) {
      requestBackgroundPermissions()
    }

    // If the app is started by scanning a QR code, it's passed to the activity as Intent.
    // If the app is already running, the Intent is passed to `onNewIntent`, assuming the activity
    // is a singleTop instance.
    readIntentUri(intent)
  }

  /** Only applicable to a list of permission names. */
  private val List<String>.areGranted: Boolean
    get() = all { checkSelfPermission(it) == PERMISSION_GRANTED }

  /** Only applicable to a list of permission names. */
  private val List<String>.shouldShowRationale: Boolean
    get() = any { ActivityCompat.shouldShowRequestPermissionRationale(this@PhoneSyncActivity, it) }

  private fun maybeRequestBackgroundPermissions(fgStatus: Map<String, Boolean>) {
    Log.i(TAG, "maybeRequestBackgroundPermissions: result of $fgStatus")
    if (!fgStatus.values.all { it }) {
      Log.i(
        TAG,
        "Not all foreground permissions are granted: $fgStatus. " +
          "Skipping background permission request.",
      )
      return
    }
    if (backgroundPermissions.areGranted) {
      Log.i(TAG, "Background permissions are already granted.")
      return
    }

    requestBackgroundPermissions()
  }

  private fun requestBackgroundPermissions() {
    // Ignore the result of requesting bg permission by passing empty listener {}.
    if (backgroundPermissions.shouldShowRationale) {
      showPermissionRationale(backgroundPermissions) {}
    } else {
      requestPermissions(backgroundPermissions) {}
    }
  }

  // The launch mode of this activity should be `singleTop`.
  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)

    readIntentUri(intent)
    val uri = intentUri
    if (uri == null) {
      Log.i(TAG, "Received intent but no URI. Ignored.")
      return
    }
    if (methodChannel.decodeAsUriElements(uri)) {
      Log.i(TAG, "Intent URI handled as UriElements: $uri")
      return
    }
  }

  /**
   * Validates the [intent] and then sets [intentUri].
   *
   * No-op if the intent is not valid.
   */
  private fun readIntentUri(intent: Intent) {
    if (intent.action != Intent.ACTION_VIEW) {
      Log.i(TAG, "Expected intent action is ACTION_VIEW. Received ${intent.action}. Ignored.")
      return
    }

    val uri = intent.data
    if (uri == null) {
      Log.w(TAG, "Intent contains null URI. Ignored")
      return
    }

    Log.i(TAG, "Setting cached Intent URI to $uri")
    intentUri = uri
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    GeneratedPluginRegistrant.registerWith(flutterEngine)
    flutterEngine.plugins.add(com.google.android.libraries.car.calendarsync.flutter.CalendarSyncMethodCallHandler())
    messageSyncMethodChannel =
      MessagingSyncMethodChannel(this, lifecycle, flutterEngine.getDartExecutor())
    trustedDeviceMethodChannel =
      TrustedDeviceMethodChannel(this, lifecycle, flutterEngine.getDartExecutor())
    methodChannel =
      ConnectedDeviceMethodChannel(this, lifecycle, flutterEngine.getDartExecutor()).apply {
        intentUri?.let { decodeAsUriElements(it) }
      }
  }

  override fun onStart() {
    super.onStart()
    methodChannel.callback = connectedDeviceManagerCallback
  }

  override fun onStop() {
    super.onStop()
    methodChannel.callback = null
  }

  private fun handleSelectDeviceRequest(resultCode: Int, data: Intent?) {
    if (resultCode != RESULT_OK) {
      Log.e(TAG, "selectDeviceLauncher received non-OK resultCode $resultCode.")
      if (resultCode == RESULT_CANCELED) {
        Log.d(TAG, "Notifying method channel that the discovery is cancelled.")
      }
      methodChannel.onAssociationDiscoveryFailed()
      return
    }
    if (data == null) {
      Log.e(TAG, "selectDeviceLauncher received null data. Ignored.")
      methodChannel.onAssociationDiscoveryFailed()
      return
    }
    methodChannel.associateDevice(data)
  }

  private fun showPermissionRationale(
    permissions: List<String>,
    requestPermissionsListener: RequestPermissionsListener,
  ) {
    PermissionRationaleDialogFragment().run {
      listener = PermissionRationaleDialogFragment.OnDismissListener {
        this@PhoneSyncActivity.requestPermissions(permissions, requestPermissionsListener)
      }
      show(supportFragmentManager, PERMISSION_DIALOG_TAG)
    }
  }

  companion object {
    private const val TAG = "PhoneSyncActivity"
    private const val PERMISSION_DIALOG_TAG = "permission_dialog_tag"
  }
}

/** A dialog fragment that displays the rationale for requesting permission. */
class PermissionRationaleDialogFragment() : DialogFragment() {
  internal var listener: OnDismissListener? = null

  override fun onCreateDialog(savedInstanceState: Bundle?): Dialog {
    return activity?.let {
      // Use the Builder class for convenient dialog construction
      with(AlertDialog.Builder(it)) {
        setMessage(R.string.permission_dialog_rationale)
        // No-op because clicking button automatically dismisses the dialog.
        setNeutralButton(R.string.ok) { _, _ -> }
        create()
      }
    } ?: throw IllegalStateException("Activity cannot be null")
  }

  override fun onDismiss(dialog: DialogInterface) {
    super.onDismiss(dialog)
    listener?.onDismiss()
  }

  fun interface OnDismissListener {
    fun onDismiss()
  }
}
