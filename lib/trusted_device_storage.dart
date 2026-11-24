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

import 'package:shared_preferences/shared_preferences.dart';

const _namePrefix = 'trusted_device_';

/// Class provides methods to store the small amount of data of trusted device
/// feature of each car using [SharedPreferences].
class TrustedDeviceStorage {
  /// Returns `true` if this is the first time that the given [carId] is
  /// enrolling as a trusted device.
  Future<bool> isFirstTimeEnrollment(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    final isReenroll = prefs.getBool('$_namePrefix$carId') ?? false;
    return !isReenroll;
  }

  /// Stores that the given [carId] has successfully enrolled as a trusted
  /// device.
  Future<void> markEnrolled(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_namePrefix$carId', true);
  }

  /// Resets the feature enrollment status for car with id [carId].
  ///
  /// Should be called when the car with id [carId] is removed from companion
  /// devices list.
  Future<void> resetStatus(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_namePrefix$carId', false);
  }
}
