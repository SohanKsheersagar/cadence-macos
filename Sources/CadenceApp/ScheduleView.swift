import SwiftUI
import CadenceCore

struct SchedulePage: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: ScheduleChoice?
    enum ScheduleChoice: String, Identifiable { case daily, sunday; var id: String { rawValue } }
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "A plan with breathing room.", subtitle: "All times are in Asia/Kolkata. Overnight blocks belong to the day they begin.")
            HStack(spacing: 16) {
                scheduleSummary("Daily schedule", subtitle: "Monday – Saturday", count: store.state.settings.weekday.count, choice: .daily)
                scheduleSummary("Sunday reset", subtitle: "Review, assess, recharge", count: store.state.settings.sunday.count, choice: .sunday)
            }
            Panel {
                Eyebrow("Gaming & light revision")
                Text("9:00–10:30 PM by default. Change the Leisure block in either schedule to adjust its time.").font(.system(size: 13)).foregroundStyle(.secondary)
                TextField("Game name", text: Binding(get: { store.state.settings.gamingName }, set: { value in var s = store.state.settings; s.gamingName = value; store.updateSettings(s) })).textFieldStyle(.roundedBorder).frame(maxWidth: 320)
                HStack(spacing: 10) {
                    ForEach(0..<7) { offset in
                        let day = offset == 6 ? 1 : offset + 2
                        let title = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][offset]
                        Toggle(title, isOn: Binding(get: { store.state.settings.gamingDays.contains(day) }, set: { selected in
                            var s = store.state.settings
                            if selected { s.gamingDays.insert(day) } else { s.gamingDays.remove(day) }
                            store.updateSettings(s)
                        })).toggleStyle(.button).tint(Theme.accent)
                    }
                }
                Text("Selected days use gaming; other days use light revision or relaxation. Sleep always comes first.").font(.caption).foregroundStyle(.secondary)
            }
            TodaySchedule()
        }.sheet(item: $editing) { choice in ScheduleEditor(isSunday: choice == .sunday).environmentObject(store) }
    }
    func scheduleSummary(_ title: String, subtitle: String, count: Int, choice: ScheduleChoice) -> some View {
        Panel {
            Eyebrow(subtitle)
            Text(title).font(.system(size: 22, weight: .medium))
            HStack {
                Text("\(count) activities").font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                Button("Edit schedule") { editing = choice }.buttonStyle(AccentButton())
            }
        }
    }
}

struct ScheduleEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var isSunday: Bool
    @State private var draft = Settings()
    @State private var loaded = false
    private var activities: Binding<[Activity]> { isSunday ? $draft.sunday : $draft.weekday }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PageHeader(title: isSunday ? "Edit Sunday" : "Edit daily schedule", subtitle: "Kolkata time · End before start means overnight. Gaps are allowed; overlaps are not.")
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(activities) { $activity in
                        ActivityEditorRow(activity: $activity) {
                            activities.wrappedValue.removeAll { $0.id == activity.id }
                        }
                        Divider()
                    }
                }.padding(4)
            }
            HStack {
                Button { activities.wrappedValue.append(Activity(name: "New activity", start: 0, end: 60, kind: .personal)) } label: { Label("Add activity", systemImage: "plus") }
                Spacer()
                Text("\(activities.wrappedValue.count) activities").font(.caption).foregroundStyle(.secondary)
            }
            if let issue = ScheduleEngine.validate(draft) { Text(issue).font(.caption).foregroundStyle(Theme.accent).fixedSize(horizontal: false, vertical: true) }
            HStack {
                Text("History keeps its saved schedule. Today's schedule updates when you save.").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save schedule") { store.updateSettings(draft); dismiss() }.buttonStyle(AccentButton()).disabled(ScheduleEngine.validate(draft) != nil).keyboardShortcut(.defaultAction)
            }
        }.padding(28).frame(width: 900, height: 690).background(Theme.background).preferredColorScheme(.dark)
            .environment(\.timeZone, ScheduleEngine.calendar.timeZone)
            .onAppear { if !loaded { draft = store.state.settings; loaded = true } }
    }
}
struct ActivityEditorRow: View {
    @Binding var activity: Activity
    var remove: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                TextField("Activity name", text: $activity.name).textFieldStyle(.roundedBorder)
                Picker("Kind", selection: $activity.kind) { ForEach(ActivityKind.allCases) { Text($0.label).tag($0) } }.labelsHidden().frame(width: 130)
            }
            DatePicker("Start", selection: minuteBinding($activity.start), displayedComponents: .hourAndMinute).frame(width: 155)
            DatePicker("End", selection: minuteBinding($activity.end), displayedComponents: .hourAndMinute).frame(width: 155)
            Button(role: .destructive, action: remove) { Image(systemName: "trash") }.help("Remove activity from this schedule")
        }
    }
    func minuteBinding(_ value: Binding<Int>) -> Binding<Date> {
        let day = ScheduleEngine.calendar.startOfDay(for: Date())
        return Binding(get: { ScheduleEngine.calendar.date(byAdding: .minute, value: value.wrappedValue, to: day)! }, set: { date in
            let components = ScheduleEngine.calendar.dateComponents([.hour, .minute], from: date)
            value.wrappedValue = components.hour! * 60 + components.minute!
        })
    }
}
