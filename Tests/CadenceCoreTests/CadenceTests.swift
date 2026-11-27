import Foundation
import CadenceCore

final class CadenceTests {
    func date(_ value: String) -> Date {
        let f = ISO8601DateFormatter()
        return f.date(from: value + "+05:30")!
    }
    func testDefaultScheduleMatchesRequestedHours() {
        let s = Settings()
        expectEqual(s.weekday.count, 16)
        expectEqual(ScheduleEngine.validate(s), nil)
        let friday = date("2026-11-27T12:00:00")
        expectEqual(DayRecord(activities: s.activities(on: friday)).studyHours, 8)
        expectEqual(s.sunday.first?.start, 420)
    }
    func testCurrentBlockAndExactBoundary() {
        let s = Settings()
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T08:44:59"))?.activity.id, "breakfast")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T08:45:00"))?.activity.id, "python")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T11:30:00"))?.activity.id, "break-am")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T12:00:00"))?.activity.id, "design")
        expectEqual(ScheduleEngine.countdown(0.1), "00:00:01")
        expectEqual(ScheduleEngine.countdown(-3), "00:00:00")
        expectEqual(ScheduleEngine.countdown(3601), "01:00:01")
    }
    func testMidnightSleepBelongsToPreviousDay() {
        let at = date("2026-11-28T01:00:00")
        let current = ScheduleEngine.current(settings: Settings(), at: at)!
        expectEqual(current.activity.kind, .sleep)
        expectEqual(ScheduleEngine.dayKey(current.start), "2026-11-27")
        expectEqual(current.end, date("2026-11-28T07:00:00"))
        expectEqual(current.end.timeIntervalSince(at), 21600)
    }
    func testSundayAndMondayHandoffs() {
        let s = Settings()
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-29T06:59:59"))?.activity.id, "sleep")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-29T07:00:00"))?.activity.id, "sun-morning")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-29T08:00:00"))?.activity.name, "BHEL mock test")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-30T00:00:00"))?.activity.id, "sun-sleep")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-30T07:00:00"))?.activity.id, "wake")
    }
    func testGamingAndSubjectRotation() {
        var s = Settings()
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T21:00:00"))?.activity.name, "GTA 6 · gaming")
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-28T21:00:00"))?.activity.name, "Light revision or relaxation")
        expectEqual(Defaults.subject(on: date("2026-11-30T08:00:00")), Defaults.subjects[0])
        expectEqual(Defaults.subject(on: date("2026-11-29T08:00:00")), Defaults.subjects[6])
        s.gamingDays = []
        expectEqual(ScheduleEngine.current(settings: s, at: date("2026-11-27T21:00:00"))?.activity.name, "Light revision or relaxation")
    }
    func testEmptyAndGappedSchedule() {
        var s = Settings(); s.weekday = []; s.sunday = []
        expectNil(ScheduleEngine.current(settings: s, at: date("2026-11-27T12:00:00")))
        expectNil(ScheduleEngine.next(settings: s, at: date("2026-11-27T12:00:00")))
        expectNil(ScheduleEngine.nextBreak(settings: s, at: date("2026-11-27T12:00:00")))
        expectEqual(DayRecord(activities: []).progress, 0)
        s.weekday = [Activity(name: "Short block", start: 600, end: 660, kind: .study)]
        expectNil(ScheduleEngine.current(settings: s, at: date("2026-11-27T12:00:00")))
        expectEqual(ScheduleEngine.next(settings: s, at: date("2026-11-27T12:00:00"))?.start, date("2026-11-28T10:00:00"))
    }
    func testTimezoneDoesNotFollowComputerTimezone() {
        let absolute = ISO8601DateFormatter().date(from: "2026-11-27T03:15:00Z")!
        expectEqual(ScheduleEngine.time(absolute), "8:45 AM")
        expectEqual(ScheduleEngine.dayKey(absolute), "2026-11-27")
        expectEqual(ScheduleEngine.current(settings: Settings(), at: absolute)?.activity.id, "python")
    }
    func testScheduleValidation() {
        let a = Activity(name: "A", start: 600, end: 660, kind: .study)
        expectNotNil(ScheduleEngine.validate([a, Activity(name: "B", start: 650, end: 700, kind: .work)]))
        expectNil(ScheduleEngine.validate([a, Activity(name: "B", start: 660, end: 700, kind: .work)]))
        expectNotNil(ScheduleEngine.validate([Activity(name: "", start: 1, end: 2, kind: .study)]))
        expectNotNil(ScheduleEngine.validate([Activity(name: "A", start: 5, end: 5, kind: .study)]))
        expectNotNil(ScheduleEngine.validate([Activity(name: "A", start: -1, end: 5, kind: .study)]))
        expectNotNil(ScheduleEngine.validate([a, a]))
        var s = Settings(); s.sunday[0].start = 400
        expectNotNil(ScheduleEngine.validate(s))
    }
    func testCompletionIsManualAndPartialWeighted() {
        let activities = Array(Defaults.weekday.prefix(4))
        var record = DayRecord(activities: activities)
        expectEqual(record.completed, 0)
        expectEqual(record.progress, 0)
        record.statuses[activities[0].id] = .completed
        record.statuses[activities[1].id] = .partial
        record.statuses[activities[2].id] = .skipped
        expectEqual(record.completed, 1)
        expectEqual(record.progress, 0.375)
        var state = AppState(); state.days["2026-11-27"] = record
        state.advanceTimer(to: date("2026-11-28T23:00:00"))
        expectEqual(state.days["2026-11-27"]!.statuses.count, 3)
    }
    func testTimerPauseResumeCapsAndDoesNotCountBreaks() {
        let start = date("2026-11-27T09:00:00")
        var s = AppState(); s.timer.remaining = 120; s.timer.start(at: start)
        s.advanceTimer(to: start.addingTimeInterval(40))
        s.timer.running = false; s.timer.lastUpdate = nil
        s.advanceTimer(to: start.addingTimeInterval(400))
        expectEqual(s.days["2026-11-27"]!.focusSeconds, 40)
        s.timer.start(at: start.addingTimeInterval(500))
        s.advanceTimer(to: start.addingTimeInterval(1000))
        expectEqual(s.days["2026-11-27"]!.focusSeconds, 120)
        expectEqual(s.timer.remaining, 0)
        expectFalse(s.timer.running)
        s.timer.phase = .rest; s.timer.reset(); s.timer.start(at: start.addingTimeInterval(1100))
        s.advanceTimer(to: start.addingTimeInterval(2000))
        expectEqual(s.days["2026-11-27"]!.focusSeconds, 120)
    }
    func testTimerSplitsMidnightAndIgnoresBackwardClock() {
        let start = date("2026-11-27T23:59:30")
        var s = AppState(); s.timer.remaining = 120; s.timer.start(at: start)
        s.advanceTimer(to: start.addingTimeInterval(-100))
        expectEqual(s.timer.remaining, 120)
        s.advanceTimer(to: start.addingTimeInterval(90))
        expectEqual(s.days["2026-11-27"]!.focusSeconds, 30)
        expectEqual(s.days["2026-11-28"]!.focusSeconds, 60)
        expectEqual(s.timer.remaining, 30)
    }
    func testPersistenceRestartAndRunningTimerRecovery() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let repository = Repository(directory: dir)
        let start = date("2026-11-27T10:00:00")
        var s = AppState(); s.ensureDay(start)
        s.days["2026-11-27"]!.statuses["python"] = .partial
        s.days["2026-11-27"]!.priorities[0].done = true
        s.study = [StudyEntry(date: start, kind: .mcq, subject: "DBMS", title: "SQL", score: 20, total: 25)]
        s.weakSubjects = ["DBMS"]
        s.settings.gamingDays = [2]
        s.timer.remaining = 60; s.timer.start(at: start)
        try repository.save(s)
        var loaded = try Repository(directory: dir).load()
        loaded.advanceTimer(to: start.addingTimeInterval(20))
        expectEqual(loaded.days["2026-11-27"]!.focusSeconds, 20)
        expectEqual(loaded.days["2026-11-27"]!.statuses["python"], .partial)
        expectTrue(loaded.days["2026-11-27"]!.priorities[0].done)
        expectEqual(loaded.study[0].score, 20)
        expectEqual(loaded.weakSubjects, ["DBMS"])
        expectEqual(loaded.settings.gamingDays, [2])
        try repository.save(loaded)
        var twice = try repository.load()
        twice.advanceTimer(to: start.addingTimeInterval(1000))
        expectEqual(twice.days["2026-11-27"]!.focusSeconds, 60)
        expectTrue(FileManager.default.fileExists(atPath: repository.url.appendingPathExtension("backup").path))
    }
    func testCorruptDataIsNotSilentlyReplaced() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let repository = Repository(directory: dir)
        let corrupt = Data("{broken".utf8)
        try corrupt.write(to: repository.url)
        expectThrows(try repository.load())
        expectEqual(try Data(contentsOf: repository.url), corrupt)
    }
    func testNotificationsHaveStableIDsNoDuplicatesAndRespectSwitches() {
        let now = date("2026-11-27T08:00:00")
        var s = Settings(); s.notifications.enabled = true
        let first = NotificationPlanner.plan(settings: s, now: now)
        let again = NotificationPlanner.plan(settings: s, now: now)
        expectEqual(first.map(\.id), again.map(\.id))
        expectEqual(Set(first.map(\.id)).count, first.count)
        expectLessOrEqual(first.count, 60)
        expectTrue(first.allSatisfy { $0.date > now && $0.date <= now.addingTimeInterval(48 * 3600) })
        expectTrue(first.contains { $0.id.contains("python.advance") && $0.date == date("2026-11-27T08:40:00") })
        expectEqual(first.filter { $0.date == date("2026-11-27T22:30:00") }.count, 1)
        s.notifications.breaks = false
        expectFalse(NotificationPlanner.plan(settings: s, now: now).contains { $0.isBreak })
        s.notifications.enabled = false
        expectTrue(NotificationPlanner.plan(settings: s, now: now).isEmpty)
    }
    func testNotificationCutoffAndWindDownIndependentOfSchedule() {
        var s = Settings(); s.notifications.enabled = true
        s.notifications.activity = false; s.notifications.advance = false; s.notifications.breaks = false; s.notifications.leisure = false
        s.weekday = []; s.sunday = []
        let plan = NotificationPlanner.plan(settings: s, now: date("2026-11-27T22:30:01"))
        expectEqual(plan.count, 2)
        expectEqual(plan.first?.date, date("2026-11-28T22:30:00"))
        s.notifications.windDown = false
        expectTrue(NotificationPlanner.plan(settings: s, now: date("2026-11-27T08:00:00")).isEmpty)
    }
    func testHistorySnapshotsDoNotChangeWithSettings() {
        var s = AppState(); let friday = date("2026-11-27T08:00:00"); s.ensureDay(friday)
        s.settings.weekday = []
        s.ensureDay(date("2026-11-28T08:00:00"))
        expectEqual(s.days["2026-11-27"]!.activities.count, 16)
        expectTrue(s.days["2026-11-28"]!.activities.isEmpty)
    }
    func testEveryDefaultBoundaryForWeek() {
        let settings = Settings()
        let first = date("2026-11-23T00:00:00")
        for offset in 0..<7 {
            let day = ScheduleEngine.calendar.date(byAdding: .day, value: offset, to: first)!
            let blocks = ScheduleEngine.occurrences(settings: settings, from: day, days: 1).filter { ScheduleEngine.dayKey($0.start) == ScheduleEngine.dayKey(day) }
            for block in blocks {
                expectEqual(ScheduleEngine.current(settings: settings, at: block.start)?.activity.id, block.activity.id)
                expectEqual(ScheduleEngine.current(settings: settings, at: block.end.addingTimeInterval(-0.01))?.activity.id, block.activity.id)
                expectFalse(ScheduleEngine.current(settings: settings, at: block.end)?.id == block.id)
            }
        }
    }
    func testWriteFailureDoesNotDestroyExistingData() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("not-a-directory")
        let original = Data("Keep this".utf8)
        try original.write(to: file)
        expectThrows(try Repository(directory: file).save(AppState()))
        expectEqual(try Data(contentsOf: file), original)
    }
    func testActivityNotificationsExplainNowAndNext() {
        var settings = Settings(); settings.notifications.enabled = true
        let plan = NotificationPlanner.plan(settings: settings, now: date("2026-11-27T08:00:00"))
        let python = plan.first { $0.id == "cadence.schedule.2026-11-27-python.start" }!
        expectEqual(python.title, "Now: Python + FastAPI")
        expectTrue(python.body.contains("Until 11:30 AM IST."))
        expectTrue(python.body.contains("Next: Break at 11:30 AM IST."))
        let atBreak = plan.filter { $0.date == date("2026-11-27T11:30:00") }
        expectEqual(atBreak.count, 1)
        expectEqual(atBreak.first!.title, "Now: Break")
        expectTrue(atBreak.first!.body.contains("Next: System Design at 12:00 PM IST."))
        expectFalse(plan.contains { $0.id == "cadence.schedule.2026-11-27-python.end" })
    }
    func testGapsGetEndReminderAndRespectSwitches() {
        var settings = Settings(); settings.notifications.enabled = true
        settings.weekday = [Activity(id: "a", name: "A", start: 600, end: 660, kind: .study), Activity(id: "b", name: "B", start: 720, end: 780, kind: .study)]
        settings.sunday = []
        let plan = NotificationPlanner.plan(settings: settings, now: date("2026-11-27T09:00:00"))
        let end = plan.first { $0.id == "cadence.schedule.2026-11-27-a.end" }!
        expectEqual(end.date, date("2026-11-27T11:00:00"))
        expectEqual(end.title, "Time block ended: A")
        expectEqual(end.body, "Next: B at 12:00 PM IST.")
        expectEqual(plan.filter { $0.date == end.date }.count, 1)
        settings.notifications.activity = false; settings.notifications.advance = false; settings.notifications.windDown = false
        expectTrue(NotificationPlanner.plan(settings: settings, now: date("2026-11-27T09:00:00")).isEmpty)
    }
    func testCompletionNoticeDoesNotMoveScheduleEarly() {
        let settings = Settings()
        let python = settings.weekday.first { $0.id == "python" }!
        let early = date("2026-11-27T10:00:00")
        let message = NotificationPlanner.completed(activity: python, on: early, settings: settings, now: early)
        expectEqual(message.title, "Completed: Python + FastAPI")
        expectEqual(message.body, "Next: Break at 11:30 AM IST.")
        expectEqual(message.id, "cadence.notice")
        expectEqual(ScheduleEngine.current(settings: settings, at: early)?.activity.id, "python")
        let late = NotificationPlanner.completed(activity: python, on: early, settings: settings, now: date("2026-11-27T12:15:00"))
        expectTrue(late.body.contains("Now: System Design."))
        expectTrue(late.body.contains("Next: Lunch and rest at 1:30 PM IST."))
    }
    func testNowNoticeHandlesEmptyAndOvernightPlans() {
        var settings = Settings()
        let message = NotificationPlanner.current(settings: settings, now: date("2026-11-28T00:30:00"))
        expectEqual(message.title, "Now: Sleep")
        expectTrue(message.body.contains("Next: Wake up and freshen up at 7:00 AM IST."))
        settings.weekday = []; settings.sunday = []
        let empty = NotificationPlanner.current(settings: settings, now: date("2026-11-27T10:00:00"))
        expectEqual(empty.title, "No activity right now")
        expectEqual(empty.body, "Nothing else is scheduled. Enjoy your rest.")
    }
}

@main enum CheckRunner {
    static func main() throws {
        let suite = CadenceTests()
        suite.testDefaultScheduleMatchesRequestedHours(); print("PASS testDefaultScheduleMatchesRequestedHours")
        suite.testCurrentBlockAndExactBoundary(); print("PASS testCurrentBlockAndExactBoundary")
        suite.testMidnightSleepBelongsToPreviousDay(); print("PASS testMidnightSleepBelongsToPreviousDay")
        suite.testSundayAndMondayHandoffs(); print("PASS testSundayAndMondayHandoffs")
        suite.testGamingAndSubjectRotation(); print("PASS testGamingAndSubjectRotation")
        suite.testEmptyAndGappedSchedule(); print("PASS testEmptyAndGappedSchedule")
        suite.testTimezoneDoesNotFollowComputerTimezone(); print("PASS testTimezoneDoesNotFollowComputerTimezone")
        suite.testScheduleValidation(); print("PASS testScheduleValidation")
        suite.testCompletionIsManualAndPartialWeighted(); print("PASS testCompletionIsManualAndPartialWeighted")
        suite.testTimerPauseResumeCapsAndDoesNotCountBreaks(); print("PASS testTimerPauseResumeCapsAndDoesNotCountBreaks")
        suite.testTimerSplitsMidnightAndIgnoresBackwardClock(); print("PASS testTimerSplitsMidnightAndIgnoresBackwardClock")
        try suite.testPersistenceRestartAndRunningTimerRecovery(); print("PASS testPersistenceRestartAndRunningTimerRecovery")
        try suite.testCorruptDataIsNotSilentlyReplaced(); print("PASS testCorruptDataIsNotSilentlyReplaced")
        suite.testNotificationsHaveStableIDsNoDuplicatesAndRespectSwitches(); print("PASS testNotificationsHaveStableIDsNoDuplicatesAndRespectSwitches")
        suite.testNotificationCutoffAndWindDownIndependentOfSchedule(); print("PASS testNotificationCutoffAndWindDownIndependentOfSchedule")
        suite.testHistorySnapshotsDoNotChangeWithSettings(); print("PASS testHistorySnapshotsDoNotChangeWithSettings")
        suite.testEveryDefaultBoundaryForWeek(); print("PASS testEveryDefaultBoundaryForWeek")
        try suite.testWriteFailureDoesNotDestroyExistingData(); print("PASS testWriteFailureDoesNotDestroyExistingData")
        suite.testActivityNotificationsExplainNowAndNext(); print("PASS testActivityNotificationsExplainNowAndNext")
        suite.testGapsGetEndReminderAndRespectSwitches(); print("PASS testGapsGetEndReminderAndRespectSwitches")
        suite.testCompletionNoticeDoesNotMoveScheduleEarly(); print("PASS testCompletionNoticeDoesNotMoveScheduleEarly")
        suite.testNowNoticeHandlesEmptyAndOvernightPlans(); print("PASS testNowNoticeHandlesEmptyAndOvernightPlans")
        print("Passed 22 test groups (\(assertionCount) assertions)")
    }
}
