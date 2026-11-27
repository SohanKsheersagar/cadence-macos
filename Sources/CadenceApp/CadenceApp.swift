import SwiftUI
import AppKit
import CadenceCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var store: AppStore?
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"), let icon = NSImage(contentsOf: url) {
            NSApplication.shared.applicationIconImage = icon
        }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        guard !ProcessInfo.processInfo.arguments.contains("--notification-diagnostics") else { return }
        store?.tick(); store?.persist()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { sender.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil) }
        return true
    }
}

@main
struct CadenceApplication: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup("Cadence", id: "main") {
            RootView().environmentObject(store).preferredColorScheme(.dark).tint(Theme.accent)
                .frame(minWidth: 1120, minHeight: 720)
                .onAppear {
                    delegate.store = store
                    if ProcessInfo.processInfo.arguments.contains("--notification-diagnostics") {
                        Task {
                            var state = store.state; state.settings.notifications.enabled = true
                            await store.notifications.diagnostics(state: state); exit(0)
                        }
                    }
                }
        }.defaultSize(width: 1320, height: 900).windowToolbarStyle(.unifiedCompact)
            .commands {
                CommandGroup(replacing: .newItem) {}
                CommandMenu("Focus") {
                    Button("Start / resume") { store.startTimer() }.keyboardShortcut("f", modifiers: [.command, .shift])
                    Button("Pause") { store.pauseTimer() }.keyboardShortcut("p", modifiers: [.command, .shift])
                }
            }
        MenuBarExtra {
            MenuCompanion().environmentObject(store)
        } label: {
            Image(systemName: "circle.lefthalf.filled").accessibilityLabel("Cadence menu bar")
            if store.state.timer.running { Text("\(Int(ceil(store.state.timer.remaining / 60)))m").monospacedDigit() }
        }.menuBarExtraStyle(.window)
        SwiftUI.Settings {
            ScrollView { PreferencesPage(notifications: store.notifications).environmentObject(store).padding(28) }.frame(width: 780, height: 750).background(Theme.background).preferredColorScheme(.dark).tint(Theme.accent)
        }
    }
}

enum Destination: String, CaseIterable, Identifiable {
    case today = "Today", schedule = "Timetable", focus = "Focus", study = "BHEL study", history = "History", preferences = "Preferences"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .today: return "square.grid.2x2"
        case .schedule: return "calendar"
        case .focus: return "timer"
        case .study: return "book.closed"
        case .history: return "chart.xyaxis.line"
        case .preferences: return "slider.horizontal.3"
        }
    }
}
struct RootView: View {
    @EnvironmentObject var store: AppStore
    @State private var destination = Destination.today
    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(Theme.border).frame(width: 1)
            VStack(spacing: 0) {
                if let error = store.error {
                    HStack(alignment: .top) { Image(systemName: "exclamationmark.triangle"); Text(error).textSelection(.enabled) }.font(.system(size: 12)).padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Theme.accent.opacity(0.12))
                }
                ScrollView {
                    Group {
                        switch destination {
                        case .today: Dashboard()
                        case .schedule: SchedulePage()
                        case .focus: FocusPage()
                        case .study: StudyPage()
                        case .history: HistoryPage()
                        case .preferences: PreferencesPage(notifications: store.notifications)
                        }
                    }.padding(32).frame(maxWidth: 1500).frame(maxWidth: .infinity)
                }
            }.background(Theme.background)
        }.background(Theme.background)
    }
    var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "circle.lefthalf.filled").font(.system(size: 26, weight: .light)).foregroundStyle(Theme.accent)
                Text("cadence").font(.system(size: 23, weight: .medium)).tracking(-0.7)
            }.padding(.horizontal, 24).padding(.top, 32).padding(.bottom, 12)
            Text("YOUR DAILY COMMAND CENTER").font(.system(size: 8, weight: .medium, design: .monospaced)).tracking(1.2).foregroundStyle(.tertiary).padding(.leading, 24).padding(.bottom, 40)
            VStack(spacing: 7) {
                ForEach(Destination.allCases.filter { $0 != .preferences }) { item in navigationButton(item) }
            }.padding(.horizontal, 14)
            Spacer()
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow("A steady pace")
                    Text("Show up.\nDo the next thing.\nLet it compound.").font(.system(size: 13)).lineSpacing(5).foregroundStyle(.secondary)
                }.padding(.horizontal, 10)
                Divider()
                navigationButton(.preferences)
                HStack(spacing: 6) {
                    Circle().fill(Theme.accent).frame(width: 4, height: 4)
                    Text("LOCAL & PRIVATE").font(.system(size: 8, design: .monospaced)).tracking(1).foregroundStyle(.tertiary)
                }.padding(.horizontal, 10)
            }.padding(.horizontal, 14).padding(.bottom, 24)
        }.frame(width: 206).background(Theme.sidebar)
    }
    func navigationButton(_ item: Destination) -> some View {
        Button { destination = item } label: {
            HStack(spacing: 12) {
                Image(systemName: item.symbol).frame(width: 20)
                Text(item.rawValue).font(.system(size: 13, weight: destination == item ? .medium : .regular))
                Spacer()
                if destination == item { RoundedRectangle(cornerRadius: 2).fill(Theme.accent).frame(width: 3, height: 14) }
            }.foregroundStyle(destination == item ? Theme.accent : Color.secondary).padding(.horizontal, 12).padding(.vertical, 12)
                .background(destination == item ? Theme.accent.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(destination == item ? .isSelected : [])
    }
}

struct MenuCompanion: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack { Eyebrow("Cadence"); Spacer(); Text("IST").font(.caption2).foregroundStyle(.secondary) }
            Text(store.current?.activity.name ?? "Unscheduled time").font(.system(size: 18, weight: .medium))
            if let current = store.current {
                Text(ScheduleEngine.countdown(current.end.timeIntervalSince(store.now))).font(.system(size: 27, weight: .light, design: .monospaced)).monospacedDigit().foregroundStyle(Theme.accent)
                CompletionPicker(activity: current.activity, date: current.start)
            }
            Divider()
            Eyebrow("Next up")
            if let next = store.next { Text("\(next.activity.name) · \(ScheduleEngine.time(next.start))").font(.system(size: 12)) }
            Eyebrow(store.state.timer.phase == .focus ? "Focus timer" : "Break timer")
            HStack {
                Text(ScheduleEngine.countdown(store.state.timer.remaining)).font(.system(size: 17, design: .monospaced)).monospacedDigit()
                Spacer()
                Button(store.state.timer.running ? "Pause" : (store.state.timer.remaining == 0 ? "Next" : "Start")) {
                    if store.state.timer.running { store.pauseTimer() } else if store.state.timer.remaining == 0 { store.nextTimerPhase() } else { store.startTimer() }
                }
            }
            Divider()
            HStack {
                Button("Open dashboard") { openWindow(id: "main"); NSApplication.shared.activate(ignoringOtherApps: true) }.buttonStyle(AccentButton())
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }.padding(22).frame(width: 340).background(Theme.background).preferredColorScheme(.dark).tint(Theme.accent)
    }
}
