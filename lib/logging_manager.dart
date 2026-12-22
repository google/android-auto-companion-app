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

import 'dart:developer';

import 'package:android_auto_companion/method_channel_handler.dart';
import 'package:flutter/services.dart';
import 'package:android_auto_companion/values/logging_constants.dart'
    as logging_constants;

/// This is a singleton method channel used to communicate between the Flutter
/// UI and phone's logging manager. This method channel should be able to
/// call method in phone's library and also handle method calls from phone's
/// platform.
class LoggingManager extends MethodChannelHandler {
  final _onLogFilesUpdatedListeners = <OnLogFilesUpdatedListener>[];

  LoggingManager() : super(MethodChannel(logging_constants.channel)) {
    methodChannel.setMethodCallHandler((MethodCall call) async {
      switch (call.method) {
        case logging_constants.ON_LOG_FILES_UPDATED:
          for (final listener in _onLogFilesUpdatedListeners) {
            listener.onLogFilesUpdated();
          }
        default:
          throw MissingPluginException();
      }
    });
  }

  /// Register the logging listener when there are updates on the logging files.
  /// e.g. when new files are generated.
  void registerOnLogFilesUpdatedListener(OnLogFilesUpdatedListener listener) {
    _onLogFilesUpdatedListeners.add(listener);
  }

  /// Unregister the logging listener to stop listening to logging file updates.
  void unregisterOnLogFilesUpdatedListener(OnLogFilesUpdatedListener listener) {
    _onLogFilesUpdatedListeners.remove(listener);
  }

  /// Returns 'true' if log file sharing is supported.
  Future<bool> get isLogSharingSupported async {
    final isSupported = await methodChannel.invokeMethod(
      logging_constants.IS_LOG_SHARING_SUPPORTED,
    );
    return isSupported ?? false;
  }

  /// Share logs through the file export UI.
  void shareLogs(List fileNames) => methodChannel.invokeMethod(
    logging_constants.SHARE_LOGS,
    {logging_constants.LOG_FILES_KEY: fileNames},
  );

  /// Generate log files for the phone and connected devices.
  void generateLogFiles() {
    invokeMethod(logging_constants.GENERATE_LOG_FILES);
  }

  /// Returns the list of strings that are the current log file names.
  Future<List<String>> fetchLogFileNames() async {
    try {
      final fileNames = await methodChannel.invokeListMethod<String>(
        logging_constants.GET_LOG_FILE_NAMES,
      );
      return fileNames ?? [];
    } on PlatformException catch (e) {
      log("Failed to fetch log file names: '${e.message}'.");
      return [];
    }
  }
}

/// Listener for log files updates.
abstract class OnLogFilesUpdatedListener {
  /// Called when log files have updates.
  void onLogFilesUpdated();
}
