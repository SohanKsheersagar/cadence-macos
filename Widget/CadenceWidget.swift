import SwiftUI
import WidgetKit
import CadenceCore

struct CadenceEntry: TimelineEntry {
    let date: Date
    let state: AppState?
    let error: String?
}
struct CadenceProvider: TimelineProvider {
    func placeholder(in context: Context) -> CadenceEntry { CadenceEntry(date: Date(), state: nil, error: "Open Cadence to begin") }
    func getSnapshot(in context: Context, completion: @escaping (CadenceEntry) -> Void) { completion(load()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<CadenceEntry>) -> Void) {
        let entry = load()
        guard let state = entry.state else { completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(900)))); return }
        let now = entry.date
        let horizon = now.addingTimeInterval(24 * 3600)
        var dates = Set<Date>([now])
        for block in ScheduleEngine.occurrences(settings: state.settings, from: now, days: 3) {
            if block.start > now && block.start <= horizon { dates.insert(block.start) }
            if block.end > now && block.end <= horizon { dates.insert(block.end) }
        }
        let midnight = ScheduleEngine.calendar.date(byAdding: .day, value: 1, to: ScheduleEngine.calendar.startOfDay(for: now))!
        dates.insert(midnight)
        let entries = dates.sorted().map { CadenceEntry(date: $0, state: state, error: nil) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(1800))))
    }
    private func load() -> CadenceEntry {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "CadenceAppGroup") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            return CadenceEntry(date: Date(), state: nil, error: "Configure the shared App Group")
        }
        let repository = Repository(directory: container.appendingPathComponent("Cadence"))
        guard FileManager.default.fileExists(atPath: repository.url.path) else {
            return CadenceEntry(date: Date(), state: nil, error: "Open Cadence to begin")
        }
        do { return CadenceEntry(date: Date(), state: try repository.load(), error: nil) }
        catch { return CadenceEntry(date: Date(), state: nil, error: "Saved data is unavailable. Open Cadence.") }
    }
}
struct CadenceWidgetView: View {
    var entry: CadenceEntry
    let accent = Color(red: 0.65, green: 0.82, blue: 0.72)
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let state = entry.state {
                let current = ScheduleEngine.current(settings: state.settings, at: entry.date)
                let next = ScheduleEngine.next(settings: state.settings, at: entry.date)
                let nextBreak = ScheduleEngine.nextBreak(settings: state.settings, at: entry.date)
                let today = state.days[ScheduleEngine.dayKey(entry.date)] ?? DayRecord(activities: state.settings.activities(on: entry.date))
                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        caption("CURRENTLY WORKING ON")
                        Text(current?.activity.name ?? "Unscheduled time").font(.system(size: 16, weight: .medium)).foregroundStyle(.white).lineLimit(2)
                        if let current { Text(current.end, style: .timer).font(.system(size: 17, weight: .light, design: .monospaced)).foregroundStyle(accent) }
                        caption("NEXT")
                        Text(next.map { "\($0.activity.name) · \(ScheduleEngine.time($0.start))" } ?? "Schedule clear").font(.system(size: 11)).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .leading, spacing: 8) {
                        caption("TODAY'S PROGRESS")
                        Text("\(today.completed) / \(today.activities.count)").font(.system(size: 23, weight: .light)).foregroundStyle(accent)
                        Text("activities completed").font(.system(size: 10)).foregroundStyle(.secondary)
                        caption("NEXT BREAK")
                        Text(nextBreak.map { ScheduleEngine.time($0.start) } ?? "None scheduled").font(.system(size: 12)).foregroundStyle(.white.opacity(0.75))
                    }
                }
            } else {
                caption("CADENCE")
                Text(entry.error ?? "Open Cadence to begin").font(.system(size: 15)).foregroundStyle(.white)
            }
        }.containerBackground(Color(red: 0.055, green: 0.063, blue: 0.071), for: .widget)
    }
    private func caption(_ text: String) -> some View { Text(text).font(.system(size: 8, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(.secondary) }
}
@main struct CadenceWidget: Widget {
    let kind = "CadenceWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CadenceProvider()) { entry in CadenceWidgetView(entry: entry) }
            .configurationDisplayName("Cadence").description("Your next block, break, and daily progress in Kolkata time.").supportedFamilies([.systemMedium])
    }
}
