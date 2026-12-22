import UserNotifications
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    MercyAdhanBridge.shared.install(engineBridge.applicationRegistrar.messenger())
  }
}


// Mercy Oceans Adhan integration
import AVFoundation
#if canImport(AlarmKit)
import AlarmKit
import SwiftUI

@available(iOS 26.0, *)
private struct MercyPrayerMetadata: AlarmMetadata {}

@available(iOS 26.0, *)
@MainActor private func mercySchedule(_ rows: [[String: Any]]) async throws {
    let manager = AlarmManager.shared
    let prefix = "AA073C3D-DA91-40F2-BC45-"
    if manager.authorizationState != .authorized {
        if rows.isEmpty { return }
        throw NSError(domain: "MercyPrayer", code: 1)
    }
    let previous = try manager.alarms
    for alarm in previous where alarm.id.uuidString.hasPrefix(prefix) {
        try manager.cancel(id: alarm.id)
    }
    var installed = [UUID]()
    do {
        for row in rows {
            guard let stamp = row["at"] as? NSNumber, let label = row["name"] as? String,
                  let index = row["id"] as? Int,
                  let id = UUID(uuidString: prefix + String(format: "%012d", index)) else { continue }
            let date = Date(timeIntervalSince1970: stamp.doubleValue / 1000)
            if date <= Date() { continue }
            let alert = AlarmPresentation.Alert(
                title: "\(label) · Mercy Oceans",
                stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.fill")
            )
            let attrs = AlarmAttributes<MercyPrayerMetadata>(
                presentation: AlarmPresentation(alert: alert),
                metadata: MercyPrayerMetadata(), tintColor: .orange
            )
            let config = AlarmManager.AlarmConfiguration<MercyPrayerMetadata>.alarm(
                schedule: .fixed(date), attributes: attrs, sound: .named("mercy_takbir.wav")
            )
            _ = try await manager.schedule(id: id, configuration: config)
            installed.append(id)
        }
    } catch {
        for id in installed { try? manager.cancel(id: id) }
        throw error
    }
}
#endif

private final class MercyAdhanBridge {
    static let shared = MercyAdhanBridge()
    private var volume: NSKeyValueObservation?
    private var channel: FlutterMethodChannel?
    func install(_ messenger: FlutterBinaryMessenger) {
        let ch = FlutterMethodChannel(name: "mercy/adhan", binaryMessenger: messenger)
        channel = ch
        volume = AVAudioSession.sharedInstance().observe(\.outputVolume, options: [.old,.new]) { _, change in
            if change.oldValue == change.newValue { return }
            DispatchQueue.main.async { ch.invokeMethod("volumeChanged", arguments: nil) }
        }
        ch.setMethodCallHandler { call, reply in
            #if canImport(AlarmKit)
            if #available(iOS 26.0, *) {
                Task { @MainActor in
                    do {
                        switch call.method {
                        case "available": reply(true)
                        case "allow":
                            let state = try await AlarmManager.shared.requestAuthorization()
                            reply(state == .authorized)
                        case "schedule":
                            guard let rows = call.arguments as? [[String: Any]] else {
                                reply(FlutterError(code: "arguments", message: "Invalid prayer list", details: nil))
                                return
                            }
                            try await mercySchedule(rows)
                            reply(true)
                        default: reply(FlutterMethodNotImplemented)
                        }
                    } catch {
                        reply(FlutterError(code: "alarm", message: error.localizedDescription, details: nil))
                    }
                }
                return
            }
            #endif
            reply(false)
        }
    }
}
