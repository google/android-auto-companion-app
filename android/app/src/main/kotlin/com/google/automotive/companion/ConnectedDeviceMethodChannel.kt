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

import android.Manifest.permission.CAMERA
import android.Manifest.permission.POST_NOTIFICATIONS
import android.app.Activity
import android.app.admin.DevicePolicyManager
import android.bluetooth.BluetoothAdapter
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.IntentSender
import android.content.ServiceConnection
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.UserManager
import android.util.Log
import androidx.core.content.getSystemService
import androidx.core.net.toUri
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.coroutineScope
import com.google.android.libraries.car.trustagent.AssociatedCar
import com.google.android.libraries.car.trustagent.ConnectedDeviceManager
import com.google.android.libraries.car.trustagent.IntermediaryFeatureManager
import com.google.android.libraries.car.trustagent.UriElements
import com.google.android.libraries.car.trustagent.AssociationRequest
import com.google.android.libraries.car.trustagent.DiscoveryRequest
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import kotlin.coroutines.resume
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.guava.await
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * The flutter method channel used to transfer connection related data between Flutter UI and
 * Android library.
 */
class ConnectedDeviceMethodChannel(
  private val contextActivity: Activity,
  lifecycle: Lifecycle,
  dartExecutor: DartExecutor,
) : MethodChannel.MethodCallHandler, DefaultLifecycleObserver {

  var callback: Callback? = null

  /**
   * Indicates whether a new scan need to be started when the app resumes.
   *
   * After a call to [scanForCarsToAssociate], this value will be reset to `false` until a new
   * [uriElements] is available.
   */
  private var hasUnscannedUriElements = false
  private var uriElements: UriElements? = null
    set(value) {
      hasUnscannedUriElements = value != null && field != value
      field = value
    }

  /**
   * Cached device IDs that initiated the connection to setup profile.
   *
   * The cached values are only kept temporarily, and only for an association, i.e. cleared on
   * disconnection so a reconnected car is not included.
   */
  private val carsForSetupProfile = mutableSetOf<UUID>()

  private val coroutineScope = lifecycle.coroutineScope

  private val methodChannel = MethodChannel(dartExecutor, ConnectedDeviceConstants.CHANNEL)
  private val uiHandler = Handler(Looper.getMainLooper())

  private var connectedDeviceManager: ConnectedDeviceManager? = null
  private var connectedDeviceManagerContinuation: CancellableContinuation<ConnectedDeviceManager>? =
    null

  private val serviceConnection =
    object : ServiceConnection {
      override fun onServiceConnected(name: ComponentName, service: IBinder) {
        val binder = service as ConnectedDeviceService.ServiceBinder
        val manager =
          binder.getService().connectedDeviceManager.apply {
            registerCallback(connectionDeviceManagerCallback)
          }
        connectedDeviceManager = manager
        Log.i(TAG, "onServiceConnected: retrieved connectedDeviceManager")
        connectedDeviceManagerContinuation?.resume(manager)
        connectedDeviceManagerContinuation = null

        for (feature in binder.getService().featureManagers) {
          if (feature is IntermediaryFeatureManager) {
            Log.i(TAG, "$feature is IntermediaryFeatureManager")
            feature.setOnCompletedListener {
              invokeMethodOnMainThread(ConnectedDeviceConstants.ON_SUW_FEATURE_SETUP_COMPLETED)
            }
          }
        }
      }

      override fun onServiceDisconnected(name: ComponentName?) {
        connectedDeviceManager?.unregisterCallback(connectionDeviceManagerCallback)
        connectedDeviceManager = null
        Log.i(TAG, "onServiceDisconnected: set connectedDeviceManager to null")
      }
    }

  private val connectionDeviceManagerCallback =
    object : ConnectedDeviceManager.Callback {
      override fun onAssociationStart() {}

      override fun onDeviceDiscovered(chooserLauncher: IntentSender) {
        Log.i(TAG, "onDeviceDiscovered: $chooserLauncher.")
        val activeCallback = callback
        if (activeCallback == null) {
          Log.w(TAG, "onDeviceDiscovered: callback is null; resetting current association.")
          onAssociationDiscoveryFailed()
          return
        }

        activeCallback.onDeviceDiscovered(chooserLauncher)
      }

      override fun onDiscoveryFailed() {
        Log.i(TAG, "onDiscoveryFailed")
        invokeMethodOnMainThread(ConnectedDeviceConstants.ON_DISCOVERY_ERROR)
      }

      override fun onAuthStringAvailable(authString: String) {
        Log.i(TAG, "onAuthStringAvailable: $authString.")
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_PAIRING_CODE_AVAILABLE,
          mapOf(ConnectedDeviceConstants.PAIRING_CODE_KEY to authString),
        )
      }

      override fun onAssociated(associatedCar: AssociatedCar) {
        Log.i(TAG, "onAssociated: ${associatedCar.deviceId}.")
        if (uriElements?.isSetupProfile == true) {
          Log.i(TAG, "onAssociated: adding car ${associatedCar.deviceId} for setup profile.")
          carsForSetupProfile.add(associatedCar.deviceId)
        }
        uriElements = null
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_ASSOCIATION_COMPLETED,
          associatedCar.toMap(),
        )
      }

      override fun onAssociationFailed(error: ConnectedDeviceManager.Callback.Error) {
        uriElements = null
        Log.i(TAG, "onAssociationFailed with error $error")
        val associationError =
          when (error) {
            ConnectedDeviceManager.Callback.Error.PEER_REMOVED_PAIRING_INFORMATION ->
              AssociationError.PEER_REMOVED_PAIRING_INFORMATION
            else -> AssociationError.UNKNOWN
          }
        val errorCode = associationError.value
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_ASSOCIATION_ERROR,
          mapOf(ConnectedDeviceConstants.ASSOCIATION_ERROR_CODE_KEY to errorCode),
        )
      }

      override fun onConnected(associatedCar: AssociatedCar) {
        Log.i(TAG, "onConnected: ${associatedCar.deviceId}.")
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_CAR_CONNECTION_STATUS_CHANGE,
          CarConnectionStatus.CONNECTED.toMapWithCarId(associatedCar.deviceId),
        )
      }

      override fun onDisconnected(associatedCar: AssociatedCar) {
        Log.i(TAG, "onDisconnected: ${associatedCar.deviceId}.")
        carsForSetupProfile.remove(associatedCar.deviceId)
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_CAR_CONNECTION_STATUS_CHANGE,
          CarConnectionStatus.DISCONNECTED.toMapWithCarId(associatedCar.deviceId),
        )
      }

      override fun onReconnectionFailed(
        associatedCar: AssociatedCar,
        error: ConnectedDeviceManager.Callback.Error,
      ) {
        Log.i(TAG, "onReconnectionFailed: ${associatedCar.deviceId} with error $error")
        val connectionStatus =
          when (error) {
            ConnectedDeviceManager.Callback.Error.PEER_REMOVED_PAIRING_INFORMATION ->
              CarConnectionStatus.PEER_REMOVED_PAIRING_INFO
            else -> CarConnectionStatus.DISCONNECTED
          }
        invokeMethodOnMainThread(
          ConnectedDeviceConstants.ON_CAR_CONNECTION_STATUS_CHANGE,
          connectionStatus.toMapWithCarId(associatedCar.deviceId),
        )
      }
    }

  private val bluetoothStateChangeReceiver =
    BluetoothStateChangeReceiver() { bluetoothState ->
      Log.i(TAG, "Bluetooth state changed to $bluetoothState.")

      val bluetoothStateString = bluetoothState.ordinal.toString()
      invokeMethodOnMainThread(
        ConnectedDeviceConstants.ON_STATE_CHANGED,
        hashMapOf(ConnectedDeviceConstants.CONNECTION_MANAGER_STATE_KEY to bluetoothStateString),
      )
    }

  init {
    methodChannel.setMethodCallHandler(this)
    lifecycle.addObserver(this)

    contextActivity.startService(createConnectedDeviceServiceIntent(contextActivity))
  }

  override fun onCreate(owner: LifecycleOwner) {
    contextActivity.bindService(
      ConnectedDeviceService.createIntent(contextActivity),
      serviceConnection,
      Context.BIND_AUTO_CREATE,
    )

    contextActivity.registerReceiver(
      bluetoothStateChangeReceiver,
      IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED),
      BluetoothAdapter.ACTION_STATE_CHANGED,
      /* scheduler= */ null,
    )
  }

  override fun onDestroy(owner: LifecycleOwner) {
    contextActivity.unbindService(serviceConnection)
    contextActivity.unregisterReceiver(bluetoothStateChangeReceiver)
    connectedDeviceManager?.unregisterCallback(connectionDeviceManagerCallback)
  }

  /**
   * Sets [uriElements] with the content of [uri].
   *
   * Always sets [uriElements]. If [uri] could not be decoded, [uriElements] is set to `null`.
   *
   * Returns `true` if the URI has been handled; `false` otherwise.
   */
  fun decodeAsUriElements(uri: Uri): Boolean {
    if (uriElements != null) {
      Log.w(TAG, "$uriElements is already set; continue to set a new value.")
    }

    val path = uri.lastPathSegment
    Log.i(TAG, "Action of URI is indicated by $path")

    uriElements =
      when (path?.lowercase()) {
        "associate" -> {
          UriElements.decodeFrom(uri)
        }
        else -> {
          Log.w(TAG, "$uri does not use a valid path: $path. Setting UriElements to null.")
          null
        }
      }
    Log.i(TAG, "Setting UriElements as $uriElements.")
    return uriElements != null
  }

  /**
   * [connectedDeviceManager] is retrieved by binding to the service. If the property is accessed
   * before the service binding, the field will be null. This suspend fun provides a guaranteed
   * non-null access.
   *
   * NOTE: Do not block waiting for this method on the main thread. If the service is not bound yet,
   * block waiting will keep the main thread from handling the service connection callback, leading
   * to ANR.
   */
  private suspend fun getConnectedDeviceManager(): ConnectedDeviceManager {
    return connectedDeviceManager
      ?: suspendCancellableCoroutine<ConnectedDeviceManager> {
        connectedDeviceManagerContinuation = it
      }
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    Log.i(TAG, "onMethodCall: ${call.method}")
    when (call.method) {
      ConnectedDeviceConstants.CLEAR_ASSOCIATION -> clearAssociation(call, result)
      ConnectedDeviceConstants.CLEAR_CURRENT_ASSOCIATION -> clearCurrentAssociation()
      ConnectedDeviceConstants.DECODE_URI -> decodeUri(call, result)
      ConnectedDeviceConstants.GET_ASSOCIATED_CARS -> retrieveAssociatedCars(result)
      ConnectedDeviceConstants.GET_CONNECTED_CARS -> retrieveConnectedCars(result)
      ConnectedDeviceConstants.IS_BLUETOOTH_ENABLED -> isBluetoothEnabled(result)
      ConnectedDeviceConstants.IS_BLUETOOTH_PERMISSION_GRANTED ->
        isBluetoothPermissionGranted(result)
      ConnectedDeviceConstants.IS_NEW_OOB_DATA_AVAILABLE -> isNewOobDataAvailable(result)
      ConnectedDeviceConstants.IS_NOTIFICATION_PERMISSION_GRANTED ->
        isNotificationPermissionGranted(result)
      ConnectedDeviceConstants.IS_QR_CODE_SUPPORTED -> result.success(true)
      ConnectedDeviceConstants.IS_SETUP_PROFILE -> isSetupProfile(call, result)
      ConnectedDeviceConstants.IS_CAMERA_PERMISSION_GRANTED -> isCameraPermissionGranted(result)
      ConnectedDeviceConstants.IS_MANAGED_PROFILE -> isManagedProfile(result)
      ConnectedDeviceConstants.OPEN_APPLICATION_DETAILS_SETTINGS ->
        openApplicationDetailsSettings(contextActivity)
      ConnectedDeviceConstants.OPEN_BLUETOOTH_SETTINGS -> openBluetoothSettings(contextActivity)
      ConnectedDeviceConstants.RENAME_CAR -> renameCar(call, result)
      ConnectedDeviceConstants.REQUEST_CAMERA_PERMISSION -> requestCameraPermission(result)
      ConnectedDeviceConstants.REQUEST_NOTIFICATION_PERMISSION -> requestNotificationPermission()
      ConnectedDeviceConstants.SCAN_FOR_CARS_TO_ASSOCIATE -> scanForCarsToAssociate(call)
      else -> result.notImplemented()
    }
  }

  private fun renameCar(call: MethodCall, result: MethodChannel.Result) {
    coroutineScope.launch {
      result.success(
        getConnectedDeviceManager().renameCar(call.argumentDeviceId, call.argumentName)
      )
    }
  }

  private fun isBluetoothPermissionGranted(result: MethodChannel.Result) {
    result.success(contextActivity.isBluetoothLePermissionsGranted)
  }

  private fun isCameraPermissionGranted(result: MethodChannel.Result) {
    result.success(contextActivity.isCameraPermissionGranted)
  }

  private fun isNotificationPermissionGranted(result: MethodChannel.Result) {
    result.success(contextActivity.isNotificationPermissionGranted)
  }

  private fun isManagedProfile(result: MethodChannel.Result) {
    Log.d(TAG, "Checking if the app is running in a managed profile.")
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      val userManager = contextActivity.getSystemService<UserManager>()
      val isManagedProfile = userManager?.isManagedProfile() == true

      Log.d(TAG, "UserManager.isManagedProfile: $isManagedProfile")
      result.success(isManagedProfile)
    } else {
      val devicePolicyManager = contextActivity.getSystemService<DevicePolicyManager>()
      val activeAdmins = devicePolicyManager?.activeAdmins
      val isProfileOwner =
        activeAdmins?.any { devicePolicyManager.isProfileOwnerApp(it.packageName) } == true

      Log.d(TAG, "DevicePolicyManager: is any active admin a profile owner: $isProfileOwner")
      result.success(isProfileOwner)
    }
  }

  private fun requestCameraPermission(result: MethodChannel.Result) {
    val permissionController =
      checkNotNull(contextActivity as? PermissionController) {
        "Context activity must implement PermissionController."
      }

    permissionController.requestPermissions(listOf(CAMERA)) { permissionStatus ->
      Log.i(TAG, "Request of camera permission is $permissionStatus")
      result.success(permissionStatus[CAMERA] ?: false)
    }
  }

  private fun requestNotificationPermission() {
    // Starting in Android 13/T, notification is a runtime permission.
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
      return
    }

    val permissionController =
      checkNotNull(contextActivity as? PermissionController) {
        "Context activity must implement PermissionController."
      }
    permissionController.requestPermissions(listOf(POST_NOTIFICATIONS)) { permissionStatus ->
      Log.i(TAG, "Request of notification permission is $permissionStatus")
    }
  }

  private fun isBluetoothEnabled(result: MethodChannel.Result) {
    coroutineScope.launch { result.success(getConnectedDeviceManager().isBluetoothEnabled) }
  }

  /** Passes whether new out of band association data is available to [result]. */
  private fun isNewOobDataAvailable(result: MethodChannel.Result) {
    result.success(hasUnscannedUriElements)
  }

  private fun isSetupProfile(call: MethodCall, result: MethodChannel.Result) {
    val deviceId = UUID.fromString(call.arguments as String)
    result.success(carsForSetupProfile.contains(deviceId))
  }

  private fun decodeUri(call: MethodCall, result: MethodChannel.Result) {
    val uri = (call.arguments as String).toUri()
    result.success(decodeAsUriElements(uri))
  }

  private fun scanForCarsToAssociate(call: MethodCall) {
    coroutineScope.launch {
      val request =
        DiscoveryRequest.Builder(contextActivity).apply {
          namePrefix = call.arguments as String
          uriElements?.deviceIdentifier?.let {
            deviceIdentifier = it
            // Reset the value because the uri element has already taken effect.
            hasUnscannedUriElements = false
          }
        }.build()
      getConnectedDeviceManager().startDiscovery(request)
    }
  }

  private fun retrieveAssociatedCars(result: MethodChannel.Result) {
    coroutineScope.launch {
      val associatedCars =
        getConnectedDeviceManager().retrieveAssociatedCars().get().map { it.toMap() }

      result.success(associatedCars)
    }
  }

  private fun retrieveConnectedCars(result: MethodChannel.Result) {
    coroutineScope.launch {
      result.success(getConnectedDeviceManager().connectedCars.map { it.toMap() })
    }
  }

  private fun clearCurrentAssociation() {
    coroutineScope.launch {
      uriElements = null
      getConnectedDeviceManager().clearCurrentAssociation()
    }
  }

  private fun clearAssociation(call: MethodCall, result: MethodChannel.Result) {
    coroutineScope.launch {
      uriElements = null
      val deviceId = UUID.fromString(call.arguments as String)

      getConnectedDeviceManager().disassociate(deviceId).await()
      result.success(null)
    }
  }

  private fun invokeMethodOnMainThread(methodName: String, args: Any = "") {
    uiHandler.post { methodChannel.invokeMethod(methodName, args) }
  }

  fun interface Callback {
    /**
     * Invoked when a companion device has been discovered.
     *
     * `chooserLauncher` should be launched by `startIntentSenderForResult`.
     */
    fun onDeviceDiscovered(chooserLauncher: IntentSender)
  }

  /** Associates the device contained by `Intent` passed to `onActivityResult`. */
  fun associateDevice(intent: Intent) {
    val request = AssociationRequest.Builder(intent).apply { oobData = uriElements?.oobData }.build()
    connectedDeviceManager?.associate(request)
    // Make the callback here instead of in the CDM callback so that the app will navigate
    // to the next page directly after the user has selected a device in CDM dialog.
    invokeMethodOnMainThread(ConnectedDeviceConstants.ON_ASSOCIATION_STARTED)
  }

  /**
   * Cleans up any incomplete discovery/association state and informs the UI that the discovery
   * dialog was not successful.
   *
   * See CompanionDeviceManager.RESULT_* for non-success codes.
   */
  fun onAssociationDiscoveryFailed() {
    clearCurrentAssociation()
    invokeMethodOnMainThread(ConnectedDeviceConstants.ON_ASSOCIATION_DISCOVERY_FAILED)
  }

  // The error code is mapped to the enum defined by the flutter side.
  private enum class AssociationError(val value: String) {
    UNKNOWN("0"),
    PEER_REMOVED_PAIRING_INFORMATION("1"),
  }


  companion object {
    private const val TAG = "ConnectedDeviceMethodChannel"

    private const val ASSOCIATION_URI_PATH = "/associate"

    /** Creates an intent of [ConnectedDeviceService] that posts a notification when connected. */
    private fun createConnectedDeviceServiceIntent(context: Context) =
      ConnectedDeviceService.createStartingIntent(
        context,
        createForegroundServiceNotification(context),
        context.foregroundServiceNotificationId,
      )
  }
}
