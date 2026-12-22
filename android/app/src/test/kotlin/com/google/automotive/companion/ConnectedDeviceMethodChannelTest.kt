package com.google.automotive.companion

import android.Manifest.permission
import android.app.Application
import android.app.PendingIntent
import android.bluetooth.BluetoothManager
import android.companion.CompanionDeviceManager
import android.content.ComponentName
import android.content.Intent
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.rule.GrantPermissionRule
import com.google.android.libraries.car.trustagent.ConnectedDeviceManager
import com.google.android.libraries.car.trustagent.DiscoveryRequest
import com.google.common.truth.Truth.assertThat
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.StandardMethodCodec
import java.nio.ByteBuffer
import org.junit.After
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.mockito.kotlin.anyOrNull
import org.mockito.kotlin.argumentCaptor
import org.mockito.kotlin.eq
import org.mockito.kotlin.mock
import org.mockito.kotlin.verify
import org.robolectric.Robolectric
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ActivityController
import org.robolectric.android.controller.ServiceController
import org.robolectric.fakes.RoboIntentSender
import org.robolectric.shadows.ShadowCompanionDeviceManager

@RunWith(AndroidJUnit4::class)
class ConnectedDeviceMethodChannelTest {
  @get:Rule
  val grantPermissionRule: GrantPermissionRule =
    GrantPermissionRule.grant(
      permission.ACCESS_BACKGROUND_LOCATION,
      permission.ACCESS_FINE_LOCATION,
      permission.BLUETOOTH_CONNECT,
      permission.BLUETOOTH_SCAN,
    )

  private val app: Application = ApplicationProvider.getApplicationContext()
  private val mockDartExecutor: DartExecutor = mock()

  private lateinit var serviceController: ServiceController<ConnectedDeviceService>
  private lateinit var activityController: ActivityController<ComponentActivity>
  private lateinit var activity: ComponentActivity
  private lateinit var connectedDeviceManager: ConnectedDeviceManager
  private lateinit var shadowCompanionDeviceManager: ShadowCompanionDeviceManager
  private lateinit var methodChannel: ConnectedDeviceMethodChannel

  @Before
  fun setUp() {
    // Enable Bluetooth before starting the service so CDM discovery accepts scan requests.
    val bluetoothManager = app.getSystemService(BluetoothManager::class.java)!!
    shadowOf(bluetoothManager.adapter).setEnabled(true)

    serviceController = Robolectric.buildService(ConnectedDeviceService::class.java).create()
    val service = serviceController.get()
    connectedDeviceManager = service.connectedDeviceManager

    activityController = Robolectric.buildActivity(ComponentActivity::class.java)
    activity = activityController.get()
    val companionDeviceManager = activity.getSystemService(CompanionDeviceManager::class.java)!!
    shadowCompanionDeviceManager = shadowOf(companionDeviceManager)

    shadowOf(app)
      .setComponentNameAndServiceForBindServiceForIntent(
        ConnectedDeviceService.createIntent(activity),
        ComponentName(activity, ConnectedDeviceService::class.java),
        service.ServiceBinder(),
      )

    methodChannel = ConnectedDeviceMethodChannel(activity, activity.lifecycle, mockDartExecutor)
    activityController.create()
    shadowOf(Looper.getMainLooper()).idle()
  }

  @After
  fun tearDown() {
    activityController.destroy()
    serviceController.destroy()
    shadowOf(Looper.getMainLooper()).idle()
  }

  @Test
  fun onDeviceDiscovered_nullCallback_clearsAssociationAndNotifiesUi() {
    // Start a CDM discovery and deliver a found device while the UI callback is null.
    val intentSender = createTestIntentSender()
    methodChannel.callback = null
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isTrue()

    shadowCompanionDeviceManager.lastAssociationCallback.onAssociationPending(intentSender)
    shadowOf(Looper.getMainLooper()).idle()

    // Verify clearCurrentAssociation() reset CDM state so a new discovery is accepted.
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isTrue()
    assertDiscoveryFailedSentToFlutter()
  }

  @Test
  fun onDeviceDiscovered_withCallback_forwardsChooserLauncher() {
    // Deliver a found device while an active UI callback is attached.
    val intentSender = createTestIntentSender()
    val mockCallback: ConnectedDeviceMethodChannel.Callback = mock()
    methodChannel.callback = mockCallback
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isTrue()

    shadowCompanionDeviceManager.lastAssociationCallback.onAssociationPending(intentSender)
    shadowOf(Looper.getMainLooper()).idle()

    // Verify the chooser IntentSender is forwarded and CDM stays in AWAITING_CHOOSER_RESULT.
    verify(mockCallback).onDeviceDiscovered(intentSender)
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isFalse()
  }

  @Test
  fun onAssociationDiscoveryFailed_clearsAssociationAndNotifiesUi() {
    // Transition into AWAITING_CHOOSER_RESULT with an active callback first.
    val intentSender = createTestIntentSender()
    methodChannel.callback = ConnectedDeviceMethodChannel.Callback {}
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isTrue()
    shadowCompanionDeviceManager.lastAssociationCallback.onAssociationPending(intentSender)
    shadowOf(Looper.getMainLooper()).idle()
    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isFalse()

    // Trigger chooser-failure cleanup directly.
    methodChannel.onAssociationDiscoveryFailed()
    shadowOf(Looper.getMainLooper()).idle()

    assertThat(connectedDeviceManager.startDiscovery(createDiscoveryRequest())).isTrue()
    assertDiscoveryFailedSentToFlutter()
  }

  private fun createDiscoveryRequest() = DiscoveryRequest.Builder(activity).apply { namePrefix = "TestCar" }.build()

  private fun createTestIntentSender(): RoboIntentSender =
    RoboIntentSender(
      PendingIntent.getActivity(app, /* requestCode= */ 0, Intent(), PendingIntent.FLAG_IMMUTABLE)
    )

  private fun assertDiscoveryFailedSentToFlutter() {
    val messageCaptor = argumentCaptor<ByteBuffer>()
    verify(mockDartExecutor as BinaryMessenger)
      .send(
        eq(ConnectedDeviceConstants.CHANNEL),
        messageCaptor.capture(),
        anyOrNull<BinaryMessenger.BinaryReply>(),
      )
    val decodedCall =
      StandardMethodCodec.INSTANCE.decodeMethodCall(
        messageCaptor.firstValue.duplicate().apply { rewind() }
      )
    assertThat(decodedCall.method)
      .isEqualTo(ConnectedDeviceConstants.ON_ASSOCIATION_DISCOVERY_FAILED)
  }
}
