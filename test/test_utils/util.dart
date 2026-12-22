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

import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:shared_preferences/shared_preferences.dart';

// Changes a car object to a Map object.
//
// The map is what should be returned by the method channel.
Map<String, String> carToMap(Car car) => {
  connected_device_constants.CAR_ID_KEY: car.id,
  connected_device_constants.CAR_NAME_KEY: car.name,
};

// Set up mock [SharedPreferences] to store feature related data in unit tests.
void setUpStorageForTest() {
  SharedPreferences.setMockInitialValues({});
}
