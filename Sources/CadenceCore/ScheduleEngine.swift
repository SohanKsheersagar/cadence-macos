import Foundation

public struct Occurrence: Identifiable {
    public var activity: Activity
    public var start: Date
    public var end: Date
    public var id: String { "\(ScheduleEngine.dayKey(start))-\(activity.id)" }
}

public enum ScheduleEngine {
    public static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return calendar
    }
    public static func dayKey(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    public static func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone; formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    public static func clock(_ minute: Int) -> String {
        let hour = minute / 60
        return String(format: "%d:%02d %@", hour % 12 == 0 ? 12 : hour % 12, minute % 60, hour < 12 ? "AM" : "PM")
    }
    public static func countdown(_ seconds: TimeInterval) -> String {
        let value = Int(ceil(max(0, seconds)))
        return String(format: "%02d:%02d:%02d", value / 3600, (value / 60) % 60, value % 60)
    }
    public static func occurrences(settings: Settings, from date: Date, days: Int = 3) -> [Occurrence] {
        let anchor = calendar.startOfDay(for: date)
        return (-1..<days).flatMap { offset -> [Occurrence] in
            let day = calendar.date(byAdding: .day, value: offset, to: anchor)!
            return settings.activities(on: day).map { activity in
                let start = calendar.date(byAdding: .minute, value: activity.start, to: day)!
                let end = calendar.date(byAdding: .minute, value: activity.duration, to: start)!
                return Occurrence(activity: activity, start: start, end: end)
            }
        }.sorted { $0.start < $1.start }
    }
    public static func current(settings: Settings, at now: Date) -> Occurrence? {
        occurrences(settings: settings, from: now, days: 1).first { $0.start <= now && now < $0.end }
    }
    public static func next(settings: Settings, at now: Date) -> Occurrence? {
        occurrences(settings: settings, from: now, days: 8).first { $0.start > now }
    }
    public static func nextBreak(settings: Settings, at now: Date) -> Occurrence? {
        occurrences(settings: settings, from: now, days: 8).first { $0.activity.kind == .rest && $0.start > now }
    }
    public static func validate(_ activities: [Activity]) -> String? {
        if Set(activities.map(\.id)).count != activities.count { return "Activity identifiers must be unique." }
        for activity in activities {
            if activity.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Every activity needs a name." }
            if !(0..<1440).contains(activity.start) || !(0..<1440).contains(activity.end) { return "Times must be between 00:00 and 23:59." }
            if activity.start == activity.end { return "Start and end times cannot be equal." }
        }
        let sorted = activities.sorted { $0.start < $1.start }
        for (index, activity) in sorted.enumerated() where sorted.count > 1 {
            let next = sorted[(index + 1) % sorted.count]
            let nextStart = next.start + (index == sorted.count - 1 ? 1440 : 0)
            if activity.start + activity.duration > nextStart { return "“\(activity.name)” overlaps “\(next.name)”. Adjust the times." }
        }
        return nil
    }
    public static func validate(_ settings: Settings) -> String? {
        if let error = validate(settings.weekday) { return "Daily schedule: \(error)" }
        if let error = validate(settings.sunday) { return "Sunday: \(error)" }
        // Check overnight handoffs between Saturday/Sunday and Sunday/Monday, too.
        for dateString in ["2026-11-28", "2026-11-29"] {
            let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd"; formatter.timeZone = calendar.timeZone
            let date = formatter.date(from: dateString)!
            let all = occurrences(settings: settings, from: date, days: 3)
            for pair in zip(all, all.dropFirst()) where pair.0.end > pair.1.start {
                return "An overnight activity overlaps the following day's schedule: \(pair.0.activity.name)."
            }
        }
        return nil
    }
}

public struct PlannedNotification: Identifiable {
    public var id: String
    public var date: Date
    public var title: String
    public var body: String
    public var isBreak: Bool
    public init(id: String, date: Date, title: String, body: String, isBreak: Bool) {
        self.id = id; self.date = date; self.title = title; self.body = body; self.isBreak = isBreak
    }
}

public enum NotificationPlanner {
    public static func plan(settings: Settings, now: Date) -> [PlannedNotification] {
        let p = settings.notifications
        guard p.enabled else { return [] }
        var result: [PlannedNotification] = []
        let horizon = now.addingTimeInterval(48 * 3600)
        for occurrence in ScheduleEngine.occurrences(settings: settings, from: now, days: 4) {
            let a = occurrence.activity
            let enabled: Bool
            switch a.kind {
            case .rest: enabled = p.breaks
            case .leisure: enabled = p.leisure
            case .windDown: enabled = false // A single fixed 10:30 PM reminder is added below.
            default: enabled = p.activity
            }
            if enabled {
                result.append(PlannedNotification(id: "cadence.schedule.\(occurrence.id).start", date: occurrence.start, title: a.kind == .rest ? "Time to step away" : a.name, body: a.kind == .rest ? "You've earned a break. Return at \(ScheduleEngine.time(occurrence.end))." : "\(ScheduleEngine.time(occurrence.start)) – \(ScheduleEngine.time(occurrence.end)) · Asia/Kolkata", isBreak: a.kind == .rest))
            }
            if a.kind.isMajor && p.advance {
                result.append(PlannedNotification(id: "cadence.schedule.\(occurrence.id).advance", date: occurrence.start.addingTimeInterval(-300), title: "Starting in five minutes", body: a.name, isBreak: false))
            }
        }
        if p.windDown {
            for offset in 0...2 {
                let day = ScheduleEngine.calendar.date(byAdding: .day, value: offset, to: ScheduleEngine.calendar.startOfDay(for: now))!
                let date = ScheduleEngine.calendar.date(byAdding: .minute, value: 1350, to: day)!
                result.append(PlannedNotification(id: "cadence.schedule.\(ScheduleEngine.dayKey(day)).wind", date: date, title: "Time to wind down", body: "Let unfinished work wait. Protect your sleep.", isBreak: false))
            }
        }
        return Array(result.filter { $0.date > now.addingTimeInterval(1) && $0.date <= horizon }.sorted { $0.date < $1.date }.prefix(60))
    }
}
