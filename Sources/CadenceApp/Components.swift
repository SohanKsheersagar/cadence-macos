import SwiftUI
import CadenceCore

enum Theme {
    static let background = Color(red: 0.055, green: 0.063, blue: 0.071)
    static let sidebar = Color(red: 0.071, green: 0.079, blue: 0.087)
    static let panel = Color(red: 0.09, green: 0.10, blue: 0.11)
    static let accent = Color(red: 0.65, green: 0.82, blue: 0.72)
    static let border = Color.white.opacity(0.085)
}
struct Panel<Content: View>: View {
    var content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) { content }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
    }
}
struct Eyebrow: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1.8).foregroundStyle(.secondary) }
}
struct PageHeader: View {
    var title: String
    var subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 32, weight: .semibold)).tracking(-1)
            Text(subtitle).font(.system(size: 13)).foregroundStyle(.secondary)
        }.padding(.bottom, 8)
    }
}
struct AccentButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).padding(.horizontal, 16).padding(.vertical, 10)
            .foregroundStyle(Theme.background).background(Theme.accent.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 8))
    }
}
struct CompletionPicker: View {
    @EnvironmentObject var store: AppStore
    var activity: Activity
    var date: Date
    var body: some View {
        Picker("Status for \(activity.name)", selection: Binding(
            get: { store.state.days[ScheduleEngine.dayKey(date)]?.statuses[activity.id] ?? .pending },
            set: { store.mark(activity, on: date, as: $0) }
        )) {
            ForEach(Completion.allCases, id: \.self) { Text($0.label).tag($0) }
        }.labelsHidden().pickerStyle(.menu).frame(width: 128)
    }
}
enum Display {
    static func date(_ date: Date, format: String = "EEEE, MMMM d") -> String {
        let formatter = DateFormatter(); formatter.timeZone = ScheduleEngine.calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.dateFormat = format
        return formatter.string(from: date)
    }
    static func focus(_ seconds: Double) -> String {
        let total = Int(max(0, seconds))
        return total < 3600 ? "\(total / 60)m \(total % 60)s" : "\(total / 3600)h \((total / 60) % 60)m"
    }
    static func hours(_ seconds: Double) -> String { String(format: "%.1f", seconds / 3600) }
}
