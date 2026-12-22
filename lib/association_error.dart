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

/// Possible error states that could result during association.
enum AssociationError {
  /// The association encountered an unknown, but unrecoverable, error.
  unknown,

  /// The association failed because the two devices were Bluetooth paired
  /// but the vehicle, but not on the current device. The Bluetooth pairing
  /// must be manually removed on the phone by the user.
  peerRemovedOnCar,
}
