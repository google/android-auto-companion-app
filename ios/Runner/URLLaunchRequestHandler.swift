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

private import AndroidAutoConnectedDeviceManager
private import AndroidAutoLogger
internal import Foundation

/// Handles an URL request during an app launch.
enum URLLaunchRequestHandler {
  private static let log = Logger(for: URLLaunchRequestHandler.self)

  /// URL query key that indicates the association is part of SUW flow.
  public static let isStartedForSetupProfileQueryKey = "isSetupProfile"

  /// Parses the URL and performs the corresponding action (if matching) on the model.
  ///
  /// - Parameters:
  ///   - url: URL to parse for the action to perform.
  ///   - model: Model on which to perform the action.
  /// - Returns: `true` if an action could be resolved from the URL and the request was handled.
  @discardableResult
  @MainActor static func handle(_ url: URL, using model: TrustedDeviceModel) -> Bool {
    guard let actionPath = ActionPath(rawValue: url.lastPathComponent) else {
      log.error("No handler for url: \(url)")
      return false
    }

    switch actionPath {
    case .associate:
      log("Handling request to associate.")
      model.onAssociationRequestReceived(request: url)
      return true
    }
  }
}

// MARK: - ActionPath

extension URLLaunchRequestHandler {
  /// Matcher for the launch path which maps to an action to perform.
  enum ActionPath: String {
    case associate = "associate"
  }
}
