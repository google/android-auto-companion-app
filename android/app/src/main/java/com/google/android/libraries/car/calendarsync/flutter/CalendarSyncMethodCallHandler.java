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

package com.google.android.libraries.car.calendarsync.flutter;

import static android.Manifest.permission.READ_CALENDAR;
import static android.Manifest.permission.WRITE_CALENDAR;
import static android.content.pm.PackageManager.PERMISSION_GRANTED;
import static androidx.core.app.ActivityCompat.requestPermissions;
import static androidx.core.content.ContextCompat.checkSelfPermission;
import static com.google.common.base.Preconditions.checkNotNull;
import static java.util.stream.Collectors.toList;

import android.app.Activity;
import android.util.Log;
import androidx.annotation.Nullable;
import androidx.annotation.VisibleForTesting;
import com.google.android.flutter.plugins.CalendarSync.Constants;
import com.google.android.libraries.car.calendarsync.feature.CalendarSyncFeature;
import com.google.android.libraries.car.calendarsync.flutter.CompanionFeatureProvider.CompanionFeatureProviderFactory;
import com.google.common.collect.ImmutableList;
import com.google.common.collect.ImmutableSet;
import com.google.common.util.concurrent.FutureCallback;
import com.google.common.util.concurrent.Futures;
import com.google.common.util.concurrent.ListenableFuture;
import com.google.common.util.concurrent.MoreExecutors;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import io.flutter.plugin.common.PluginRegistry.RequestPermissionsResultListener;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.json.JSONArray;

/**
 * CalendarSync Flutter Plugin to communicate with the Flutter TrustDeviceApp. Permissions are
 * platform specific and require a View to work, and are thus handled are handled in the plugin.
 */
public class CalendarSyncMethodCallHandler
    implements FlutterPlugin, ActivityAware, MethodCallHandler, RequestPermissionsResultListener {

  private static final String[] REQUIRED_PERMISSIONS = {READ_CALENDAR, WRITE_CALENDAR};
  private static final String TAG = "CalendarSyncMethodCallHandler";

  private Activity activity;
  private MethodChannel channel;

  /** Set to true when the flutter activity is destroyed. */
  private boolean destroyed = false;

  @VisibleForTesting CalendarViewItemData calendarViewItemData;
  @VisibleForTesting ListenableFuture<CompanionFeatureProvider> managerProviderFuture;

  @Nullable private Result grantPermissionsResult;
  @Nullable private CompanionFeatureProvider companionFeatureProvider;

  @Override
  public void onAttachedToActivity(ActivityPluginBinding binding) {
    activity = binding.getActivity();
    binding.addRequestPermissionsResultListener(this);
  }

  @Override
  public void onReattachedToActivityForConfigChanges(ActivityPluginBinding binding) {
    activity = binding.getActivity();
    binding.addRequestPermissionsResultListener(this);
  }

  @Override
  public void onDetachedFromActivity() {
    activity = null;
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    activity = null;
  }

  @Override
  public void onAttachedToEngine(FlutterPluginBinding binding) {
    if (calendarViewItemData == null) {
      calendarViewItemData =
          new CalendarViewItemData(binding.getApplicationContext().getContentResolver());
    }
    if (managerProviderFuture == null) {
      managerProviderFuture =
          new CompanionFeatureProviderFactory(binding.getApplicationContext()).createAsync();
    }
    channel = new MethodChannel(binding.getBinaryMessenger(), Constants.CHANNEL);
    channel.setMethodCallHandler(this);
  }

  @Override
  public void onDetachedFromEngine(FlutterPluginBinding binding) {
    channel.setMethodCallHandler(null);
    channel = null;
    if (companionFeatureProvider != null) {
      companionFeatureProvider.close();
      companionFeatureProvider = null;
    } else {
      managerProviderFuture.cancel(/* mayInterruptIfRunning= */ false);
    }
    destroyed = true;
  }

  @Override
  public void onMethodCall(MethodCall call, Result result) {
    Futures.addCallback(
        managerProviderFuture,
        new FutureCallback<CompanionFeatureProvider>() {
          @Override
          public void onSuccess(CompanionFeatureProvider provider) {
            // TODO When rewriting this in Kotlin the scope should take care of this.
            if (destroyed) {
              return;
            }
            companionFeatureProvider = provider;
            CalendarSyncFeature feature = provider.getCompanionFeature(CalendarSyncFeature.class);
            onMethodCallWithFeature(call, result, checkNotNull(feature));
          }

          @Override
          public void onFailure(Throwable t) {
            throw new IllegalStateException(t);
          }
        },
        MoreExecutors.directExecutor());
  }

  @Override
  public boolean onRequestPermissionsResult(
      int requestCode, String[] permissions, int[] grantResults) {
    if (activity == null) {
      Log.e(TAG, "Activity is null in onRequestPermissionsResult");
      return false;
    }
    handlePermissionsRequest(permissions, grantResults);
    return true;
  }

  private void onMethodCallWithFeature(
      MethodCall call, Result result, CalendarSyncFeature feature) {
    try {
      switch (call.method) {
        case Constants.METHOD_HAS_PERMISSIONS -> result.success(hasPermissions());
        case Constants.METHOD_REQUEST_PERMISSIONS -> {
          if (grantPermissionsResult != null) {
            result.error(
                "ERROR_ALREADY_REQUESTING_PERMISSIONS",
                "A request for permissions is already running, please wait for it to finish before"
                    + " making another request",
                null);
            return;
          }
          grantPermissionsResult = result;
          requestCalendarPermissions();
        }
        case Constants.METHOD_RETRIEVE_CALENDARS -> {
          if (hasPermissions()) {
            List<CalendarViewItem> calendarList = calendarViewItemData.getCalendarViewItems();
            result.success(toJsonArrayString(calendarList));
          } else {
            result.error(
                "READ_CALENDAR_PERMISSION_NOT_GRANTED",
                "Permission to read calendar was not granted.",
                null);
          }
        }
        case Constants.METHOD_DISABLE_CAR -> {
          feature.disableCar(UUID.fromString(carIdFromMethodCall(call)));
          result.success(null);
        }
        case Constants.METHOD_ENABLE_CAR -> {
          feature.enableCar(UUID.fromString(carIdFromMethodCall(call)));
          result.success(null);
        }
        case Constants.METHOD_IS_CAR_ENABLED ->
            result.success(feature.isCarEnabled(UUID.fromString(carIdFromMethodCall(call))));
        case Constants.METHOD_FETCH_CALENDAR_IDS_TO_SYNC -> {
          UUID deviceId = UUID.fromString(carIdFromMethodCall(call));
          Set<String> calendarIdsToSync = feature.getCalendarIdsToSync(deviceId);
          result.success(ImmutableList.copyOf(calendarIdsToSync));
        }
        case Constants.METHOD_STORE_CALENDAR_IDS_TO_SYNC -> {
          Collection<String> calendarIdsList = call.argument(Constants.ARGUMENT_CALENDARS);
          feature.setCalendarIdsToSync(
              ImmutableSet.copyOf(calendarIdsList),
              UUID.fromString(call.argument(Constants.ARGUMENT_CAR_ID)));
          result.success(null);
        }
        default -> result.notImplemented();
      }
    } catch (IllegalArgumentException e) {
      result.error("INVALID_OR_MISSING_CAR_IDENTIFIER", e.getLocalizedMessage(), e);
    }
  }

  private static String carIdFromMethodCall(MethodCall call) {
    try {
      return call.argument(Constants.ARGUMENT_CAR_ID);
    } catch (ClassCastException e) {
      return call.arguments();
    }
  }

  /**
   * Defaulting permission code used to 0 assuming no other permissions are requested at this
   * instant.
   */
  private void requestCalendarPermissions() {
    requestPermissions(activity, REQUIRED_PERMISSIONS, /* requestCode= */ 0);
  }

  private boolean hasPermissions() {
    for (String permission : REQUIRED_PERMISSIONS) {
      if (checkSelfPermission(activity, permission) != PERMISSION_GRANTED) {
        return false;
      }
    }
    return true;
  }

  private void handlePermissionsRequest(String[] permissions, int[] grantResults) {
    if (grantPermissionsResult == null) {
      Log.e(
          TAG,
          "grantPermissionsResult is null. handlePermissionsRequest shouldn't have been called.");
      return;
    }

    boolean granted = true;
    for (int i = 0; i < permissions.length; i++) {
      granted = granted && (grantResults[i] == PERMISSION_GRANTED);
    }

    grantPermissionsResult.success(granted);
    grantPermissionsResult = null;
  }

  /** Returns a string of {@link CalendarViewItem}s converted to a json array */
  @VisibleForTesting
  static String toJsonArrayString(List<CalendarViewItem> calendarList) {
    return new JSONArray(calendarList.stream().map(CalendarViewItem::toJson).collect(toList()))
        .toString();
  }
}
