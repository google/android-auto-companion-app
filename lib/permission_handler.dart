// Copyright 2026 Google LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//      http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';

/// Displays a dialog requesting Bluetooth permission. This method will
/// handle the resolution of the type of device (i.e. Android or iOS) that
/// the user is currently on.
///
/// Note, that this method calls `Theme.of`, so it cannot be called in
/// `initState`. Instead, utilize `didChangeDependencies()`.
Future<void> showBluetoothPermissionDialog(BuildContext context) async {
  final dialogContent = Theme.of(context).platform == TargetPlatform.android
      ? await _bluetoothDialogContentForAndroid(context)
      : _bluetoothDialogContentForIos(context);

  await OpenSettingsAlert.showRequestingPermissionsDialog(
    context: context,
    title: dialogContent.title,
    content: dialogContent.content,
  );
}

/// Resolves the information that should be displayed in a dialog for a
/// bluetooth permission request on an Android device.
Future<_DialogContent> _bluetoothDialogContentForAndroid(
  BuildContext context,
) async {
  final androidInfo = await DeviceInfoPlugin().androidInfo;
  final androidSdk = androidInfo.version.sdkInt;
  final strings = StringLocalizations.of(context);

  if (androidSdk < 29) {
    return _DialogContent(
      title: strings.bluetoothPermissionAlertDialogTitleAndroidBeforeSdk29,
      content: strings.bluetoothPermissionAlertDialogContentAndroidBeforeSdk29,
    );
  }

  if (androidSdk < 31) {
    return _DialogContent(
      title: strings.bluetoothPermissionAlertDialogTitleAndroid,
      content: strings.bluetoothPermissionAlertDialogContentAndroid,
    );
  }

  return _DialogContent(
    title: strings.bluetoothPermissionAlertDialogTitleAndroidSdk31,
    content: strings.bluetoothPermissionAlertDialogContentAndroidSdk31,
  );
}

/// Resolves the information that should be displayed in a dialog for a
/// bluetooth permission request on an iOS device.
_DialogContent _bluetoothDialogContentForIos(BuildContext context) {
  final strings = StringLocalizations.of(context);
  return _DialogContent(
    title: strings.bluetoothPermissionAlertDialogTitleIos,
    content: strings.bluetoothPermissionAlertDialogContentIos,
  );
}

/// Displays a dialog requesting camera permission.
///
/// Invokes [onCancelPressed] if the user cancels the permission dialog.
Future<void> showCameraPermissionDialog(
  BuildContext context, {
  required VoidCallback onCancelPressed,
}) async {
  final strings = StringLocalizations.of(context);
  final dialogContent = _DialogContent(
    title: strings.cameraPermissionAlertDialogTitle,
    content: strings.cameraPermissionAlertDialogContent,
  );

  await OpenSettingsAlert.showRequestingPermissionsDialog(
    context: context,
    title: dialogContent.title,
    content: dialogContent.content,
    onCancelPressed: onCancelPressed,
  );
}

/// Represents the data that will be displayed in a dialog.
class _DialogContent {
  final String title;
  final String content;

  const _DialogContent({required this.title, required this.content});
}
