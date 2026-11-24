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

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ensures that the `PackageInfo` class will return the specified
/// [versionNumber].
void mockPackageInfo(String versionNumber) {
  MethodChannel('dev.fluttercommunity.plus/package_info')
      .setMockMethodCallHandler((MethodCall methodCall) async {
        if (methodCall.method != 'getAll') {
          return null;
        }
        return <String, dynamic>{
          'appName': 'Android Auto Companion',
          'packageName': 'com.google.automotive.companion',
          'version': versionNumber,
          'buildNumber': '1',
          'buildSignature': '',
        };
      });
}

/// Ensures that `DeviceInfoPlugin().androidInfo` returns the specified [sdk].
void mockAndroidSdkVersion(int sdk) {
  final handler = (MethodCall methodCall) async {
    if (methodCall.method != 'getAndroidDeviceInfo' &&
        methodCall.method != 'getDeviceInfo') {
      return null;
    }
    return <String, dynamic>{
      'version': <String, dynamic>{
        'sdkInt': sdk,
        'codename': 'codename',
        'incremental': '',
        'release': '$sdk',
      },
      'board': '',
      'bootloader': '',
      'brand': '',
      'device': '',
      'display': '',
      'fingerprint': '',
      'hardware': '',
      'host': '',
      'id': '',
      'manufacturer': '',
      'model': '',
      'product': '',
      'name': '',
      'supported32BitAbis': <String>[],
      'supported64BitAbis': <String>[],
      'supportedAbis': <String>[],
      'tags': '',
      'type': '',
      'isPhysicalDevice': true,
      'freeDiskSize': 1000,
      'totalDiskSize': 2000,
      'systemFeatures': <String>[],
      'serialNumber': '',
      'isLowRamDevice': false,
      'physicalRamSize': 4000,
      'availableRamSize': 2000,
      'time': 0,
    };
  };
  MethodChannel('dev.fluttercommunity.plus/device_info')
      .setMockMethodCallHandler(handler);
  MethodChannel('dev.fluttercommunity.plus/device_info')
      .setMockMethodCallHandler(handler);
}
