import AppKit
import Combine
import CadenceCore
import WidgetKit

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var state: AppState
    @Published private(set) var now = Date()
    @Published var error: String?
    let repository: Repository
    let notifications = Notifications()
    private let persistenceLocked: Bool
    private var clock: Timer?
    private var observers: [NSObjectProtocol] = []
    private var lastSave = Date.distantPast
    private var lastRefresh = Date.distantPast
    private var lastWidgetRefresh = Date.distantPast

    init() {
        let group = Bundle.main.object(forInfoDictionaryKey: "CadenceAppGroup") as? String
        let sharedDirectory = group.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }?.appendingPathComponent("Cadence")
        let directory = ProcessInfo.processInfo.environment["CADENCE_DATA_DIR"].map { URL(fileURLWithPath: $0) } ?? sharedDirectory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Cadence")
        repository = Repository(directory: directory)
        do { state = try repository.load(); persistenceLocked = false }
        catch {
            state = AppState(); persistenceLocked = true
            self.error = "Could not read saved data. Your original file is preserved at \(repository.url.path). Quit and restore a valid backup before making changes. \(error.localizedDescription)"
        }
        state.ensureDay(now)
        state.advanceTimer(to: now)
        if !persistenceLocked { persist() }
        clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.pauseTimer() }
        })
        observers.append(center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.tick(); self?.refreshNotifications() }
        })
        if !ProcessInfo.processInfo.arguments.contains("--notification-diagnostics") { refreshNotifications() }
    }
    var todayKey: String { ScheduleEngine.dayKey(now) }
    var today: DayRecord { state.days[todayKey] ?? DayRecord(activities: state.settings.activities(on: now)) }
    var current: Occurrence? { ScheduleEngine.current(settings: state.settings, at: now) }
    var next: Occurrence? { ScheduleEngine.next(settings: state.settings, at: now) }
    var nextBreak: Occurrence? { ScheduleEngine.nextBreak(settings: state.settings, at: now) }
    var subject: String { Defaults.subject(on: now) }
    var showBreak: Bool {
        guard let current, current.activity.kind == .rest else { return false }
        if let snooze = state.snoozedBreak, snooze.occurrenceID == current.id, now < snooze.until { return false }
        return true
    }
    func persist() {
        guard !persistenceLocked else { return }
        do {
            try repository.save(state); lastSave = Date()
            if Bundle.main.object(forInfoDictionaryKey: "CadenceAppGroup") != nil, lastSave.timeIntervalSince(lastWidgetRefresh) >= 60 {
                WidgetCenter.shared.reloadTimelines(ofKind: "CadenceWidget"); lastWidgetRefresh = lastSave
            }
        }
        catch { self.error = "Changes could not be saved: \(error.localizedDescription). Keep Cadence open and check the data folder." }
    }
    func tick() {
        let date = Date()
        let oldDay = todayKey
        let wasRunning = state.timer.running
        now = date
        state.ensureDay(date)
        state.advanceTimer(to: date)
        if oldDay != todayKey || (wasRunning && (!state.timer.running || date.timeIntervalSince(lastSave) >= 15)) { persist() }
        if date.timeIntervalSince(lastRefresh) >= 60 || (wasRunning && !state.timer.running) { refreshNotifications() }
    }
    func refreshNotifications() { lastRefresh = Date(); notifications.refresh(state, at: now) }
    func enableNotifications() async {
        guard await notifications.enable() else { return }
        var settings = state.settings; settings.notifications.enabled = true
        updateSettings(settings)
        notifications.announce(NotificationPlanner.current(settings: settings, now: Date()))
    }
    func testNotification() {
        var message = NotificationPlanner.current(settings: state.settings, now: Date())
        message.title = "Test · " + message.title
        message.date = Date().addingTimeInterval(5)
        notifications.announce(message)
    }
    func updateSettings(_ settings: Settings) {
        guard let issue = ScheduleEngine.validate(settings) else {
            state.settings = settings
            state.days[todayKey]?.activities = settings.activities(on: now)
            persist(); refreshNotifications(); return
        }
        error = issue
    }
    func mark(_ activity: Activity, on date: Date, as status: Completion) {
        state.ensureDay(date)
        let previous = state.days[ScheduleEngine.dayKey(date)]?.statuses[activity.id] ?? .pending
        state.days[ScheduleEngine.dayKey(date)]?.statuses[activity.id] = status
        persist()
        if status == .completed && previous != .completed && state.settings.notifications.enabled && state.settings.notifications.activity {
            notifications.announce(NotificationPlanner.completed(activity: activity, on: date, settings: state.settings, now: Date()))
        }
    }
    func status(for occurrence: Occurrence) -> Completion { state.days[ScheduleEngine.dayKey(occurrence.start)]?.statuses[occurrence.activity.id] ?? .pending }
    func priorityTitle(_ id: String, title: String) {
        guard let i = state.days[todayKey]?.priorities.firstIndex(where: { $0.id == id }) else { return }
        state.days[todayKey]?.priorities[i].title = title; persist()
    }
    func togglePriority(_ id: String) {
        guard let i = state.days[todayKey]?.priorities.firstIndex(where: { $0.id == id }) else { return }
        state.days[todayKey]?.priorities[i].done.toggle(); persist()
    }
    func addPriority() { state.days[todayKey]?.priorities.append(Priority(title: "")); persist() }
    func removePriority(_ id: String) { state.days[todayKey]?.priorities.removeAll { $0.id == id }; persist() }
    func resetToday() {
        pauseTimer()
        state.days[todayKey]?.statuses = [:]
        state.days[todayKey]?.focusSeconds = 0
        if let priorities = state.days[todayKey]?.priorities {
            state.days[todayKey]?.priorities = priorities.map { value in var p = value; p.done = false; return p }
        }
        persist()
    }
    func startTimer() { now = Date(); state.timer.start(at: now); persist(); refreshNotifications() }
    func pauseTimer() {
        now = Date(); state.advanceTimer(to: now)
        state.timer.running = false; state.timer.lastUpdate = nil; persist(); refreshNotifications()
    }
    func resetTimer() { pauseTimer(); state.timer.reset(); persist(); refreshNotifications() }
    func stopTimer() { pauseTimer(); state.timer.phase = .focus; state.timer.reset(); persist(); refreshNotifications() }
    func nextTimerPhase() {
        pauseTimer(); state.timer.phase = state.timer.phase == .focus ? .rest : .focus
        state.timer.reset(); persist()
    }
    func configureTimer(focus: Int, rest: Int) {
        guard (1...720).contains(focus), (1...180).contains(rest) else { return }
        pauseTimer(); state.timer.focusMinutes = focus; state.timer.breakMinutes = rest
        state.timer.phase = .focus; state.timer.reset(); persist()
    }
    func followCurrentBlock() {
        guard let current, current.end > now else { return }
        pauseTimer(); state.timer.phase = .focus; state.timer.remaining = current.end.timeIntervalSince(now)
        startTimer()
    }
    func snooze(minutes: Int) {
        guard let current else { return }
        state.snoozedBreak = SnoozedBreak(occurrenceID: current.id, until: Date().addingTimeInterval(Double(minutes * 60)))
        persist(); refreshNotifications()
    }
    func addStudy(_ entry: StudyEntry) {
        guard !entry.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, entry.score.isFinite, entry.total.isFinite, entry.score >= 0, entry.total >= entry.score else { return }
        state.study.insert(entry, at: 0); persist()
    }
    func toggleStudy(_ id: String) {
        guard let i = state.study.firstIndex(where: { $0.id == id }) else { return }
        state.study[i].done.toggle(); persist()
    }
    func removeStudy(_ id: String) { state.study.removeAll { $0.id == id }; persist() }
    func toggleWeak(_ subject: String) {
        if state.weakSubjects.contains(subject) { state.weakSubjects.remove(subject) } else { state.weakSubjects.insert(subject) }
        persist()
    }
}
