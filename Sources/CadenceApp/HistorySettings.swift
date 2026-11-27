import SwiftUI
import AppKit
import CadenceCore

struct HistoryPage: View {
    @EnvironmentObject var store: AppStore
    @State private var expanded: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "Progress, in perspective.", subtitle: "An honest record of your days. Unfinished work can wait until tomorrow.")
            let days = store.state.days.keys.sorted(by: >)
            if days.isEmpty { Text("Your history will appear as you use Cadence.").foregroundStyle(.secondary) }
            ForEach(days, id: \.self) { key in
                if let record = store.state.days[key] {
                    Panel {
                        HStack {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(key == store.todayKey ? "Today · \(key)" : key).font(.system(size: 19, weight: .medium))
                                Text("\(record.completed) / \(record.activities.count) completed · \(Display.focus(record.focusSeconds)) focus · \(Display.hours(record.studyHours * 3600)) h scheduled study").font(.system(size: 12)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int((record.progress * 100).rounded()))%").font(.system(size: 28, weight: .light)).foregroundStyle(Theme.accent)
                            Button { expanded = expanded == key ? nil : key } label: { Image(systemName: expanded == key ? "chevron.up" : "chevron.down") }.help("Show daily details")
                        }
                        ProgressView(value: record.progress).tint(Theme.accent)
                        if expanded == key {
                            ForEach(record.activities) { activity in
                                HStack {
                                    Text(activity.name).font(.system(size: 12))
                                    Spacer()
                                    Text((record.statuses[activity.id] ?? .pending).label).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Divider()
                            ForEach(record.priorities.filter { !$0.title.isEmpty }) { priority in
                                Label(priority.title, systemImage: priority.done ? "checkmark.circle" : "circle").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct PreferencesPage: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject var notifications: Notifications
    @State private var confirmReset = false
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "Make it yours.", subtitle: "Local data. Native tools. A little less noise.")
            Panel {
                Eyebrow("Wallpaper & app logo")
                HStack(spacing: 16) {
                    if let icon = NSImage(named: "AppIcon") {
                        Image(nsImage: icon).resizable().scaledToFit().frame(width: 64, height: 64).accessibilityLabel("Cadence app logo")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("A quieter desktop.").font(.system(size: 19, weight: .medium))
                        Text("Matching 4K wallpaper with your default timetable and three priority slots.").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let wallpaper = Bundle.main.url(forResource: "Cadence-Wallpaper-4K", withExtension: "png") {
                        Button("View wallpaper") { NSWorkspace.shared.open(wallpaper) }.buttonStyle(AccentButton())
                        Button("Show file") { NSWorkspace.shared.activateFileViewerSelecting([wallpaper]) }
                    }
                }
                Text("To use it, choose the image in System Settings → Wallpaper. This is a static reference; your live progress stays in Cadence.").font(.caption).foregroundStyle(.secondary)
            }
            Panel {
                Eyebrow("Notifications")
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Know what's now. Know what's next.").font(.system(size: 19, weight: .medium))
                        Text("macOS banners and sounds announce your current activity and what's next while you use other apps. Enable below to allow notifications, then keep Cadence in the menu bar.").font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 30)
                    if store.state.settings.notifications.enabled {
                        Button("Turn off") { var s = store.state.settings; s.notifications.enabled = false; store.updateSettings(s) }
                    } else {
                        Button("Enable reminders…") {
                            Task { await store.enableNotifications() }
                        }.buttonStyle(AccentButton())
                    }
                }
                Divider()
                notificationToggle("Activity starts, ends & completion", keyPath: \.activity)
                notificationToggle("Five minutes before major activities", keyPath: \.advance)
                notificationToggle("When breaks begin", keyPath: \.breaks)
                notificationToggle("Gaming or revision period", keyPath: \.leisure)
                notificationToggle("10:30 PM wind-down reminder", keyPath: \.windDown)
                notificationToggle("Focus and break timer finishes", keyPath: \.timer)
                Divider()
                HStack { Text("Permission: \(notifications.permission)").font(.caption).foregroundStyle(.secondary); Spacer(); Button("Refresh status") { store.refreshNotifications() } }
                HStack {
                    Button("Send test in 5 seconds") { store.testNotification() }.disabled(!store.state.settings.notifications.enabled)
                    Text("Switch to another app to check the banner and sound.").font(.caption).foregroundStyle(.secondary)
                }
                Text(notifications.summary).font(.caption).foregroundStyle(.secondary)
                if let failure = notifications.failure { Text(failure).font(.caption).foregroundStyle(Theme.accent) }
                Text("Cadence queues up to 60 schedule reminders over the next 48 hours, plus timer and snooze alerts. Keep it running in the menu bar for continuous coverage. Focus / Do Not Disturb may silence banners.").font(.caption).foregroundStyle(.secondary)
            }
            Panel {
                Eyebrow("Your data")
                Text("Saved on this Mac as an atomic JSON file, with a previous-save backup.").font(.system(size: 13))
                Text(store.repository.url.path).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).textSelection(.enabled)
                HStack {
                    Button("Reveal data file") { NSWorkspace.shared.activateFileViewerSelecting([store.repository.url]) }
                    Spacer()
                    Button("Reset today's progress…", role: .destructive) { confirmReset = true }
                }
                Text("Reset clears today's statuses, recorded focus, and priority checkmarks. Priority text, study logs, settings, and other days are kept.").font(.caption).foregroundStyle(.secondary)
            }
            Panel {
                Eyebrow("A daily home screen")
                Text("Cadence stays available in the menu bar after you close its window. Click its icon to return to your day.").font(.system(size: 13)).foregroundStyle(.secondary)
                Text("To start at login: System Settings → General → Login Items → Open at Login → +, then choose Cadence.app. Nothing is enabled automatically.").font(.system(size: 12)).foregroundStyle(.secondary)
                Text("Desktop widget source and setup are in the delivered Widget folder. The command-line build does not install a widget extension.").font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }.task { await notifications.updatePermission() }
            .alert("Reset today's progress?", isPresented: $confirmReset) {
                Button("Reset today", role: .destructive) { store.resetToday() }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Today's timer will pause. Activity marks, focus time, and priority checkmarks for today will be cleared.") }
    }
    func notificationToggle(_ title: String, keyPath: WritableKeyPath<NotificationPreferences, Bool>) -> some View {
        Toggle(title, isOn: Binding(get: { store.state.settings.notifications[keyPath: keyPath] }, set: { value in
            var s = store.state.settings; s.notifications[keyPath: keyPath] = value; store.updateSettings(s)
        })).toggleStyle(.switch).controlSize(.small).font(.system(size: 12))
    }
}
