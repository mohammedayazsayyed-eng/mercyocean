import BackgroundTasks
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
    MercyRenewal.shared.register()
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
@MainActor private func mercySchedule(_ rows: [[String: Any]], refillOnly: Bool = false) async throws {
    let manager = AlarmManager.shared
    let prefix = "AA073C3D-DA91-40F2-BC45-"
    if manager.authorizationState != .authorized {
        if rows.isEmpty { return }
        throw NSError(domain: "MercyPrayer", code: 1)
    }
    let previous = try manager.alarms
    let keep = Set(rows.compactMap { row -> UUID? in
        guard let index = row["id"] as? Int else { return nil }
        return UUID(uuidString:prefix + String(format:"%012d",index))
    })
    let existing = Set(previous.map { $0.id })
    if !refillOnly {
        for alarm in previous where alarm.id.uuidString.hasPrefix(prefix) && !keep.contains(alarm.id) {
            try manager.cancel(id: alarm.id)
        }
    }
    var installed = [UUID]()
    do {
        for row in rows {
            guard let stamp = row["at"] as? NSNumber, let label = row["name"] as? String,
                  let index = row["id"] as? Int,
                  let id = UUID(uuidString: prefix + String(format: "%012d", index)) else { continue }
            let date = Date(timeIntervalSince1970: stamp.doubleValue / 1000)
            try Task.checkCancellation()
            if date <= Date() || existing.contains(id) { continue }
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
            if call.method == "renewPlan" {
                guard let string = call.arguments as? String else {
                    reply(FlutterError(code:"plan",message:"Invalid reminder data",details:nil))
                    return
                }
                Task { @MainActor in
                    MercyRenewal.shared.replace(Data(string.utf8), reply:reply)
                }
                return
            }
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

// Local queue for Mercy Oceans. Data contains event times and labels only.
private struct MercyEntry: Codable {
    let at: Int64
    let notice: Int64
    let slot: Int
    let alarm: Bool
    let name: String
    let title: String
    let body: String
    let payload: String
    var date: Date { Date(timeIntervalSince1970: Double(at) / 1000) }
    var id: Int { 565000 + Int((at / 1000) % 100000000) * 10 + slot }
}
@MainActor private final class MercyRenewal {
    static let shared = MercyRenewal()
    static let taskID = "com.naqshbandi.mercyocean.prayer.refresh"
    private let cache = "mercy.prayer.rolling.v1"
    private let noticeID = 564199
    private var tail: Task<Void,Never>?
    private var registered = false
    private let center = UNUserNotificationCenter.current()

    func register() {
        registered = BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.taskID, using: .main) { task in
            Task { @MainActor in
                MercyRenewal.shared.run(task)
            }
        }
    }
    private func request() {
        guard registered else { return }
        let req = BGAppRefreshTaskRequest(identifier: Self.taskID)
        req.earliestBeginDate = Date().addingTimeInterval(18 * 3600)
        do { try BGTaskScheduler.shared.submit(req) }
        catch { NSLog("Prayer background refresh unavailable: %@", error.localizedDescription) }
    }
    private func run(_ task: BGTask) {
        let previous = tail
        let job = Task { @MainActor in
            await previous?.value
            var success = false
            defer { task.setTaskCompleted(success: success) }
            do {
                try Task.checkCancellation()
                guard let data = UserDefaults.standard.data(forKey: cache) else {success = true; return}
                let rows = try JSONDecoder().decode([MercyEntry].self, from: data)
                guard rows.contains(where: { $0.date > Date() }) else {success = true; return}
                request()
                try await apply(rows, background: true)
                success = true
            } catch { NSLog("Prayer refill deferred: %@", error.localizedDescription) }
        }
        tail = job
        task.expirationHandler = { job.cancel() }
    }

    func replace(_ data: Data, reply: @escaping FlutterResult) {
        let previous = tail
        tail = Task { @MainActor in
            await previous?.value
            do {
                let rows = try JSONDecoder().decode([MercyEntry].self, from: data)
                let defaults = UserDefaults.standard
                if rows.isEmpty {
                    defaults.removeObject(forKey: cache)
                    BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.taskID)
                } else {
                    defaults.set(data, forKey: cache)
                    request()
                }
                try await apply(rows, background: false)
                reply(true)
            } catch {
                reply(FlutterError(code:"prayer-refresh", message:error.localizedDescription, details:nil))
            }
        }
    }

    private func add(_ row: MercyEntry, notice: Bool = false) async throws {
        try Task.checkCancellation()
        guard row.date > Date() else { return }
        let id = notice ? noticeID : row.id
        let content = UNMutableNotificationContent()
        content.title = row.title
        content.body = row.body
        let adhan = row.slot < 5 && !notice
        let ending = !notice && row.slot >= 5 && row.slot < 10
        if ending {
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue:"mercy_soft_bell_v1.wav"))
        } else {
            content.sound = adhan ? UNNotificationSound(named: UNNotificationSoundName(rawValue:"mercy_takbir.wav")) : .default
        }
        // Matches flutter_local_notifications 18.0.1 so existing tap handling stays active.
        content.userInfo = ["NotificationId":id,"title":row.title,"payload":row.payload,
            "presentAlert":true,"presentSound":!adhan,"presentBanner":true,
            "presentList":true,"presentBadge":false,"mercyRolling":true,"mercySoftBell":ending]
        var calendar = Calendar(identifier:.gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT:0)!
        var parts = calendar.dateComponents([.year,.month,.day,.hour,.minute,.second], from:row.date)
        parts.timeZone = calendar.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching:parts,repeats:false)
        try await center.add(UNNotificationRequest(identifier:String(id),content:content,trigger:trigger))
    }

    private func apply(_ rows: [MercyEntry], background: Bool) async throws {
        let now = Date()
        let future = rows.filter { $0.date > now }
        let pending = await center.pendingNotificationRequests()
        let ours = pending.filter { request in
            let id = Int(request.identifier) ?? -1
            return request.content.userInfo["mercyRolling"] != nil ||
                (564000..<564050).contains(id) || (564100..<564155).contains(id)
        }
        let limit = max(0,min(60,63-(pending.count-ours.count)))
        let regular = Array(future.filter { !$0.alarm }.prefix(limit))
        let alarms = Array(future.filter { $0.alarm }.prefix(45))
        let wanted = Set(regular.map { String($0.id) })
        if !background {
            let stale = ours.filter { !wanted.contains($0.identifier) && ($0.identifier != String(noticeID) || rows.isEmpty) }
            if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers:stale.map { $0.identifier }) }
        }
        if rows.isEmpty || !alarms.isEmpty || !background {
            #if canImport(AlarmKit)
            if #available(iOS 26.0, *) {
                let list: [[String:Any]] = alarms.map { ["name":$0.name, "id":$0.id, "at":NSNumber(value:$0.at)] }
                try await mercySchedule(list, refillOnly:background)
            } else if !alarms.isEmpty { throw NSError(domain:"MercyAlarm",code:2) }
            #else
            if !alarms.isEmpty { throw NSError(domain:"MercyAlarm",code:2) }
            #endif
        }
        if rows.isEmpty { return }
        if limit == 0 && future.contains(where: { !$0.alarm }) { throw NSError(domain:"MercyCapacity",code:1) }
        let installed = Set(ours.filter { req in
            let info = req.content.userInfo
            return !((info["payload"] as? String)?.hasPrefix("mercy-end:") == true && info["mercySoftBell"] == nil)
        }.map { $0.identifier })
        for item in regular {
            if installed.contains(String(item.id)) { continue }
            try await add(item)
        }
        // Do not postpone the warning unless the new queue is actually present.
        try Task.checkCancellation()
        let current = await center.pendingNotificationRequests()
        let live = Set(current.map { $0.identifier })
        for item in regular where item.date.timeIntervalSinceNow > 2 && !live.contains(String(item.id)) {
            throw NSError(domain:"MercyCapacity",code:2)
        }
        guard let last = [regular.last,alarms.last].compactMap({$0}).min(by:{$0.at < $1.at}) else {return}
        let notice = last.notice
        // Once within the final day, keep the existing warning rather than nagging again.
        guard notice > Int64(Date().timeIntervalSince1970*1000) else {return}
        let alert = MercyEntry(at:notice,notice:notice,slot:10,alarm:false,name:"",
            title:"Prayer Reminders 🌙",
            body:"Open Mercy Oceans to continue receiving your daily prayer reminders.",
            payload:"mercy-renew")
        try await add(alert, notice:true)
    }
}
