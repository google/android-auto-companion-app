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

public import AndroidAutoConnectedDeviceManager

/// Make app info available for plugins.
///
/// This interface is a static value that can be accessed by plugins. The intent here is to
/// explicitly provide information that plugins may need. Typically the app delegate
/// will specify this information upon startup.
public enum AppPluginInterface {
  @MainActor public static var provider: AppInfoProvider?
}

/// Provides information about the current app.
///
/// This is a mechanism by which plugins can get information about the app.
@MainActor public protocol AppInfoProvider {
  /// Common connection manager used within the app.
  var connectionManager: CoreBluetoothConnectionManager { get }
}
