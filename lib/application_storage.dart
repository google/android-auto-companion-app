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

/// Class provides methods to store the data related to application
/// configuration using [SharedPreferences].
class ApplicationStorage {
  static const _lastSelectedCarIdKey = 'lastSelectedCarId';
  static const _hasDisplayedPromotionalPageKey = 'hasDisplayedPromotionalPage';

  /// Returns the unique identifier for the car that the user last selected to
  /// view in the application.
  ///
  /// If the user has not selected a car before (e.g. this is the first time the
  /// user is associating a vehicle), then an empty string is returned.
  Future<String> fetchLastSelectedCarId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastSelectedCarIdKey) ?? '';
  }

  /// Sets the given [carId] as the car the user last selected to view.
  Future<void> setLastSelectedCarId(String carId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSelectedCarIdKey, carId);
  }

  /// Returns whether the app has shown a promotional page that directs the user
  /// to the Remote Setup feature before starting association.
  Future<bool> fetchHasDisplayedPromotionalPage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasDisplayedPromotionalPageKey) ?? false;
  }

  /// Stores that the app has shown a promotional page that directs the user to
  /// the Remote Setup feature.
  Future<void> setDisplayedGoogleServicesPromotionalPage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasDisplayedPromotionalPageKey, true);
  }
}
