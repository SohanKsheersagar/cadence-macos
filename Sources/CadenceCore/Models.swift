import Foundation

public enum ActivityKind: String, Codable, CaseIterable, Identifiable {
    case routine, exercise, study, work, rest, meal, leisure, windDown, sleep, personal
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .windDown: return "Wind down"
        default: return rawValue.capitalized
        }
    }
    public var symbol: String {
        switch self {
        case .study: return "book.closed"
        case .work: return "laptopcomputer"
        case .exercise: return "figure.strengthtraining.traditional"
        case .rest: return "cup.and.saucer"
        case .meal: return "fork.knife"
        case .leisure: return "gamecontroller"
        case .sleep, .windDown: return "moon"
        case .personal: return "sparkle"
        case .routine: return "sun.horizon"
        }
    }
    public var isMajor: Bool { [.study, .work, .exercise].contains(self) }
}

public struct Activity: Codable, Identifiable, Equatable {
    public var id: String
    public var name: String
    public var start: Int
    public var end: Int
    public var kind: ActivityKind
    public init(id: String = UUID().uuidString, name: String, start: Int, end: Int, kind: ActivityKind) {
        self.id = id; self.name = name; self.start = start; self.end = end; self.kind = kind
    }
    public var duration: Int { end > start ? end - start : 1440 - start + end }
}

public enum Completion: String, Codable, CaseIterable {
    case pending, completed, partial, skipped
    public var label: String {
        switch self {
        case .pending: return "Not marked"
        case .completed: return "Completed"
        case .partial: return "Partial"
        case .skipped: return "Skipped"
        }
    }
    public var credit: Double { self == .completed ? 1 : (self == .partial ? 0.5 : 0) }
}

public struct Priority: Codable, Identifiable {
    public var id = UUID().uuidString
    public var title: String
    public var done = false
    public init(title: String) { self.title = title }
}

public struct DayRecord: Codable {
    public var activities: [Activity]
    public var statuses: [String: Completion] = [:]
    public var priorities: [Priority] = [Priority(title: "Complete a Python / FastAPI lesson"), Priority(title: "Understand one system design concept"), Priority(title: "Solve 25 BHEL practice questions")]
    public var focusSeconds: Double = 0
    public init(activities: [Activity]) { self.activities = activities }
    public var completed: Int { activities.filter { statuses[$0.id] == .completed }.count }
    public var progress: Double {
        activities.isEmpty ? 0 : activities.reduce(0) { $0 + (statuses[$1.id] ?? .pending).credit } / Double(activities.count)
    }
    public var studyHours: Double { Double(activities.filter { $0.kind == .study }.reduce(0) { $0 + $1.duration }) / 60 }
}

public struct NotificationPreferences: Codable, Equatable {
    public var enabled = false
    public var activity = true
    public var advance = true
    public var breaks = true
    public var leisure = true
    public var windDown = true
    public var timer = true
    public init() {}
}

public struct Settings: Codable, Equatable {
    public var weekday = Defaults.weekday
    public var sunday = Defaults.sunday
    public var gamingDays: Set<Int> = [1, 2, 4, 6] // Gregorian weekdays: Sunday = 1.
    public var gamingName = "GTA 6"
    public var notifications = NotificationPreferences()
    public init() {}
    public func activities(on date: Date) -> [Activity] {
        let weekdayNumber = ScheduleEngine.calendar.component(.weekday, from: date)
        return (weekdayNumber == 1 ? sunday : weekday).map { activity in
            var result = activity
            if activity.kind == .leisure {
                result.name = gamingDays.contains(weekdayNumber) ? "\(gamingName) · gaming" : "Light revision or relaxation"
            }
            return result
        }.sorted { $0.start < $1.start }
    }
}

public enum StudyEntryKind: String, Codable, CaseIterable, Identifiable {
    case topic, mcq, mock, error
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .topic: return "Topics"
        case .mcq: return "MCQ practice"
        case .mock: return "Mock tests"
        case .error: return "Error log"
        }
    }
}

public struct StudyEntry: Codable, Identifiable {
    public var id = UUID().uuidString
    public var date: Date
    public var kind: StudyEntryKind
    public var subject: String
    public var title: String
    public var notes: String
    public var score: Double
    public var total: Double
    public var done = false
    public init(date: Date = Date(), kind: StudyEntryKind, subject: String, title: String, notes: String = "", score: Double = 0, total: Double = 0) {
        self.date = date; self.kind = kind; self.subject = subject; self.title = title; self.notes = notes; self.score = score; self.total = total
    }
}

public enum TimerPhase: String, Codable { case focus, rest }
public struct FocusTimer: Codable {
    public var focusMinutes = 25
    public var breakMinutes = 5
    public var phase: TimerPhase = .focus
    public var remaining: Double = 25 * 60
    public var running = false
    public var lastUpdate: Date?
    public init() {}
    public var duration: Double { Double(phase == .focus ? focusMinutes : breakMinutes) * 60 }
    public mutating func reset() { running = false; lastUpdate = nil; remaining = duration }
    public mutating func start(at now: Date) {
        guard remaining > 0 else { return }
        running = true; lastUpdate = now
    }
    public mutating func advance(to now: Date) -> (start: Date, end: Date)? {
        guard running, let lastUpdate, now > lastUpdate else { return nil }
        let delta = min(now.timeIntervalSince(lastUpdate), remaining)
        let credit = phase == .focus ? (lastUpdate, lastUpdate.addingTimeInterval(delta)) : nil
        remaining = max(0, remaining - delta)
        self.lastUpdate = now
        if remaining == 0 { running = false; self.lastUpdate = nil }
        return credit
    }
}

public struct SnoozedBreak: Codable {
    public var occurrenceID: String
    public var until: Date
    public init(occurrenceID: String, until: Date) { self.occurrenceID = occurrenceID; self.until = until }
}

public struct AppState: Codable {
    public var version = 1
    public var settings = Settings()
    public var days: [String: DayRecord] = [:]
    public var timer = FocusTimer()
    public var study: [StudyEntry] = []
    public var weakSubjects: Set<String> = []
    public var snoozedBreak: SnoozedBreak?
    public init() {}
    public mutating func ensureDay(_ date: Date) {
        let key = ScheduleEngine.dayKey(date)
        if days[key] == nil { days[key] = DayRecord(activities: settings.activities(on: date)) }
    }
    public mutating func advanceTimer(to now: Date) {
        guard let interval = timer.advance(to: now) else { return }
        var cursor = interval.start
        while cursor < interval.end {
            let nextDay = ScheduleEngine.calendar.date(byAdding: .day, value: 1, to: ScheduleEngine.calendar.startOfDay(for: cursor))!
            let end = min(nextDay, interval.end)
            ensureDay(cursor)
            days[ScheduleEngine.dayKey(cursor)]!.focusSeconds += end.timeIntervalSince(cursor)
            cursor = end
        }
    }
}

public enum Defaults {
    private static func a(_ id: String, _ name: String, _ start: Int, _ end: Int, _ kind: ActivityKind) -> Activity {
        Activity(id: id, name: name, start: start, end: end, kind: kind)
    }
    public static let weekday: [Activity] = [
        a("wake", "Wake up and freshen up", 420, 435, .routine),
        a("workout", "Workout", 435, 495, .exercise),
        a("breakfast", "Shower and breakfast", 495, 525, .meal),
        a("python", "Python + FastAPI", 525, 690, .study),
        a("break-am", "Break", 690, 720, .rest),
        a("design", "System Design", 720, 810, .study),
        a("lunch", "Lunch and rest", 810, 870, .meal),
        a("bhel", "BHEL Engineer Trainee preparation", 870, 1020, .study),
        a("break-pm", "Break", 1020, 1035, .rest),
        a("project", "Backend project development", 1035, 1110, .study),
        a("refresh", "Refresh", 1110, 1140, .rest),
        a("jobs", "Job applications and referrals", 1140, 1200, .work),
        a("dinner", "Dinner and family", 1200, 1260, .meal),
        a("leisure", "Gaming or light revision", 1260, 1350, .leisure),
        a("wind", "Wind down", 1350, 1380, .windDown),
        a("sleep", "Sleep", 1380, 420, .sleep)
    ]
    public static let sunday: [Activity] = [
        a("sun-morning", "Morning routine", 420, 480, .routine),
        a("sun-mock", "BHEL mock test", 480, 630, .study),
        a("sun-analysis", "Mock test analysis", 630, 690, .study),
        a("sun-revision", "Weekly technical revision", 690, 780, .study),
        a("sun-lunch", "Lunch", 780, 840, .meal),
        a("sun-project", "Project review", 840, 930, .study),
        a("sun-jobs", "Job application review", 930, 990, .work),
        a("sun-personal", "Personal time", 990, 1260, .personal),
        a("sun-leisure", "Gaming or light revision", 1260, 1350, .leisure),
        a("sun-wind", "Wind down", 1350, 1380, .windDown),
        a("sun-sleep", "Sleep", 1380, 420, .sleep)
    ]
    public static let subjects = ["Data Structures and Algorithms", "DBMS and SQL", "Operating Systems", "Computer Networks", "Computer Organization and Architecture + Digital Logic", "TOC, Compiler Design, Software Engineering and Discrete Mathematics", "Mock test and analysis"]
    public static func subject(on date: Date) -> String {
        subjects[(ScheduleEngine.calendar.component(.weekday, from: date) + 5) % 7]
    }
}
