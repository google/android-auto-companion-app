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

internal import Flutter

/// Wrap the `Flutter` method call and result closure in a `Sendable` struct so it can be passed
/// across isolation boundaries without compilation errors.
///
/// Unfortunately, Flutter hasn't provided any support for Swift concurrency, nor have I found any
/// `FlutterMethodChannel` documentation clarifying the thread behavior on iOS. If we had a
/// guarantee that the method call handler would always be called on the main thread this wrapper
/// would not be necessary. Instead we have to work with what we know and wrap the `Flutter`
/// function call primitives in a `Sendable` struct. The way the function is being processed should
/// be safe as we are only calling it on the `MainActor`.
struct SendableFlutterFunction: @unchecked Sendable {
  let call: FlutterMethodCall
  let result: FlutterResult

  init(call: FlutterMethodCall, result: @escaping FlutterResult) {
    self.call = call
    self.result = result
  }
}
