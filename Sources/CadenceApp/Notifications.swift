import Foundation
import UserNotifications
import CadenceCore

@MainActor
final class Notifications: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var permission = "Not requested"
    @Published var summary = "Reminders are off"
    @Published var failure: String?
    private let center = UNUserNotificationCenter.current()
    private var revision = 0
    private var refreshTask: Task<Void, Never>?
    private var enabled = false
    override init() { super.init(); center.delegate = self }

    func enable() async -> Bool {
        do {
            let allowed = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await updatePermission()
            return allowed
        } catch { failure = error.localizedDescription; return false }
    }
    func updatePermission() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: permission = "Allowed"
        case .denied: permission = "Denied — enable Cadence in System Settings → Notifications"
        case .notDetermined: permission = "Not requested"
        @unknown default: permission = "Unknown"
        }
    }
    static func trigger(for date: Date) -> UNCalendarNotificationTrigger {
        var components = ScheduleEngine.calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        components.timeZone = ScheduleEngine.calendar.timeZone
        components.calendar = ScheduleEngine.calendar
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }
    func refresh(_ state: AppState, at now: Date) {
        enabled = state.settings.notifications.enabled
        revision += 1
        let revision = revision
        let previousTask = refreshTask
        previousTask?.cancel()
        refreshTask = Task {
            // Finish any in-flight add before removing obsolete requests from the next queue.
            await previousTask?.value
            guard !Task.isCancelled, revision == self.revision else { return }
            await updatePermission()
            guard !Task.isCancelled, revision == self.revision else { return }
            var planned = NotificationPlanner.plan(settings: state.settings, now: now)
            if state.settings.notifications.enabled {
                if state.timer.running && state.settings.notifications.timer {
                    planned.append(PlannedNotification(id: "cadence.timer", date: max(now, state.timer.lastUpdate ?? now).addingTimeInterval(state.timer.remaining), title: state.timer.phase == .focus ? "Focus session complete" : "Break complete", body: state.timer.phase == .focus ? "Take a moment to rest. Your focus time has been saved." : "Start your next session when you're ready.", isBreak: false))
                }
                if state.settings.notifications.breaks, let snooze = state.snoozedBreak, snooze.until > now {
                    planned.append(PlannedNotification(id: "cadence.snooze", date: snooze.until, title: "Your break reminder", body: "Time to step away. You've earned a break.", isBreak: true))
                }
            }
            let pending = await center.pendingNotificationRequests()
            guard !Task.isCancelled, revision == self.revision else { return }
            let ids = Set(planned.map(\.id))
            center.removePendingNotificationRequests(withIdentifiers: pending.filter { $0.identifier.hasPrefix("cadence.") && !ids.contains($0.identifier) && ($0.identifier != "cadence.notice" || !enabled) }.map(\.identifier))
            guard state.settings.notifications.enabled, permission == "Allowed" else {
                summary = state.settings.notifications.enabled ? "Waiting for notification permission" : "Reminders are off"
                return
            }
            failure = nil
            for item in planned {
                guard !Task.isCancelled, revision == self.revision else { return }
                let content = UNMutableNotificationContent()
                content.title = item.title; content.body = item.body; content.sound = .default
                do { try await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: Self.trigger(for: item.date))) }
                catch { failure = error.localizedDescription }
            }
            if let last = planned.map(\.date).max() {
                summary = "\(planned.count) reminders queued through \(ScheduleEngine.dayKey(last)) at \(ScheduleEngine.time(last)) IST"
            } else { summary = "No upcoming reminders enabled" }
        }
    }
    func announce(_ item: PlannedNotification) {
        Task {
            await updatePermission()
            guard enabled else { return }
            guard permission == "Allowed" else { failure = "Allow Cadence notifications in System Settings → Notifications first."; return }
            let content = UNMutableNotificationContent()
            content.title = item.title; content.body = item.body; content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, item.date.timeIntervalSinceNow), repeats: false)
            do {
                try await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
                if !enabled { center.removePendingNotificationRequests(withIdentifiers: [item.id]) }
            } catch { failure = error.localizedDescription }
        }
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    func diagnostics(state: AppState) async {
        let planned = NotificationPlanner.plan(settings: state.settings, now: Date())
        for item in planned {
            guard let trigger = Self.trigger(for: item.date).nextTriggerDate(), abs(trigger.timeIntervalSince(item.date)) < 1.1 else {
                print("FAIL: calendar trigger mismatch: \(item.id)"); exit(1)
            }
        }
        await updatePermission()
        let pending = await center.pendingNotificationRequests()
        print("Notification diagnostics: \(planned.count) native calendar triggers validated; permission: \(permission); pending OS requests: \(pending.count). No permission requested.")
        let delivered = await center.deliveredNotifications()
        for notification in delivered where notification.request.identifier == "cadence.notice" {
            print("Delivered by macOS: \(notification.request.content.title) — \(notification.request.content.body)")
        }
    }
}
