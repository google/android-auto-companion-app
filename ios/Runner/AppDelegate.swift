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
internal import Flutter
internal import MetricKit
internal import UIKit

// The main application delegate.
@main
class AppDelegate: FlutterAppDelegate {
  nonisolated private static let log = Logger(for: AppDelegate.self)

  private var trustedDeviceMethodChannel: TrustedDeviceMethodChannel!
  private var calendarSyncMethodChannel: CalendarSyncMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let window = window {
      let controller = window.rootViewController as! FlutterViewController

      // Setup Flutter channel
      trustedDeviceMethodChannel = TrustedDeviceMethodChannel(controller)
      let connectionManager = trustedDeviceMethodChannel.connectionManager
      calendarSyncMethodChannel =
        CalendarSyncMethodChannel(controller, connectionManager: connectionManager)

      AppPluginInterface.provider = SimpleAppInfoProvider(model: trustedDeviceMethodChannel)

      GeneratedPluginRegistrant.register(with: self)
    }

    UNUserNotificationCenter.current().delegate = self

    MXMetricManager.shared.add(self)

    return true
  }

  override func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
  ) -> Bool {
    guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
      let url = userActivity.webpageURL
    else {
      return false
    }
    Self.log("Application did receive browsing webpage URL: \(url)")
    return URLLaunchRequestHandler.handle(url, using: trustedDeviceMethodChannel)
  }

  override func application(
    _ application: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    Self.log("Application did open URL: \(url)")
    return URLLaunchRequestHandler.handle(url, using: trustedDeviceMethodChannel)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {

    // Ensures that notifications when the app is in the foreground are displayed.
    if #available(iOS 14, *) {
      completionHandler([.banner, .badge, .list, .sound])
    } else {
      completionHandler([.alert, .badge, .sound])
    }
  }
}

// MARK: - MXMetricManagerSubscriber

extension AppDelegate: MXMetricManagerSubscriber {
  /// Process the received metrics payloads.
  ///
  /// For now just log the data on device.
  ///
  /// - Parameter payloads: Metric payloads that were posted on this device.
  nonisolated func didReceive(_ payloads: [MXMetricPayload]) {
    Self.log("Received \(payloads.count) metric payloads.")

    for payload in payloads {
      if let cpuMetrics = payload.cpuMetrics {
        publish(cpuMetrics)
      }

      if let memoryMetrics = payload.memoryMetrics {
        publish(memoryMetrics)
      }

      if let runtimeMetrics = payload.applicationTimeMetrics {
        publish(runtimeMetrics)
      }

      // Process the custom metrics.
      if let signpostMetrics = payload.signpostMetrics {
        for signpostMetric in signpostMetrics {
          publish(signpostMetric)
        }
      }
    }
  }

  nonisolated private func publish(_ metric: MXCPUMetric) {
    Self.log(
      "Received cpu metrics.",
      metadata: [
        "type": "CumulativeCPUTime",
        "value": metric.cumulativeCPUTime.value,
        "unit": metric.cumulativeCPUTime.unit.symbol,
      ]
    )
  }

  nonisolated private func publish(_ metric: MXMemoryMetric) {
    Self.log(
      "Received memory metrics.",
      metadata: [
        "type": "Memory",
        "peakUsage": metric.peakMemoryUsage.value,
        "peakUsageUnit": metric.peakMemoryUsage.unit.symbol,
        "averageSuspended": metric.averageSuspendedMemory.averageMeasurement.value,
        "averageSuspendedUnit": metric.averageSuspendedMemory.averageMeasurement
          .unit.symbol,
        "averageSuspendedSampleCount": metric.averageSuspendedMemory.sampleCount,
        "averageSuspendedStandardDeviation": metric.averageSuspendedMemory
          .standardDeviation,
      ]
    )
  }

  nonisolated private func publish(_ metric: MXAppRunTimeMetric) {
    Self.log(
      "Received runtime metrics.",
      metadata: [
        "type": "Runtime",
        "cumulativeForegroundTime": metric.cumulativeForegroundTime.value,
        "cumulativeForegroundTimeUnit": metric.cumulativeForegroundTime.unit.symbol,
        "cumulativeBackgroundTime": metric.cumulativeBackgroundTime.value,
        "cumulativeBackgroundTimeUnit": metric.cumulativeBackgroundTime.unit.symbol,
      ]
    )
  }

  nonisolated private func publish(_ metric: MXSignpostMetric) {
    Self.log(
      "Received custom metric.",
      metadata: [
        "type": "Count",
        "signpost": metric.signpostName,
        "category": metric.signpostCategory,
        "count": metric.totalCount,
      ]
    )

    if let intervalData = metric.signpostIntervalData {
      publish(metric: metric, intervalData: intervalData)
    }
  }

  nonisolated private func publish(metric: MXSignpostMetric, intervalData: MXSignpostIntervalData) {
    if let averageMemory = intervalData.averageMemory {
      publishIntervalAverageMemory(averageMemory, metric: metric)
    }

    if let cumulativeCPUTime = intervalData.cumulativeCPUTime {
      publishIntervalCumulativeCPUTime(cumulativeCPUTime, metric: metric)
    }

    let histogram = intervalData.histogrammedSignpostDuration
    publishHistogram(histogram, metric: metric)
  }

  nonisolated private func publishIntervalAverageMemory(
    _ averageMemory: MXAverage<UnitInformationStorage>,
    metric: MXSignpostMetric
  ) {
    Self.log(
      "Received custom metric interval memory data.",
      metadata: [
        "type": "IntervalAverageMemory",
        "signpost": metric.signpostName,
        "category": metric.signpostCategory,
        "value": averageMemory.averageMeasurement.value,
        "unit": averageMemory.averageMeasurement.unit.symbol,
        "sampleCount": averageMemory.sampleCount,
        "standardDeviation": averageMemory.standardDeviation,
      ]
    )
  }

  nonisolated private func publishIntervalCumulativeCPUTime(
    _ cumulativeCPUTime: Measurement<UnitDuration>,
    metric: MXSignpostMetric
  ) {
    Self.log(
      "Received custom metric interval CPU data.",
      metadata: [
        "type": "IntervalCumulativeCPUTime",
        "signpost": metric.signpostName,
        "category": metric.signpostCategory,
        "value": cumulativeCPUTime.value,
        "unit": cumulativeCPUTime.unit.symbol,
      ]
    )
  }

  nonisolated private func publishHistogram(
    _ histogram: MXHistogram<UnitDuration>, metric: MXSignpostMetric
  ) {
    Self.log("Received histogram for: \(metric.signpostCategory).\(metric.signpostName)")
    for bucket in histogram.bucketEnumerator {
      if let bucket = bucket as? MXHistogramBucket {
        Self.log(
          "Received custom metric histogram bucket.",
          metadata: [
            "type": "HistogramBucket",
            "signpost": metric.signpostName,
            "category": metric.signpostCategory,
            "start": bucket.bucketStart.value,
            "end": bucket.bucketEnd.value,
            "count": bucket.bucketCount,
          ]
        )
      }
    }
  }
}
