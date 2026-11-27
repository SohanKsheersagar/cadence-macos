import SwiftUI
import CadenceCore

struct Dashboard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                PageHeader(title: "Make room for what matters.", subtitle: Display.date(store.now) + "  ·  A steady day, one block at a time.")
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text(Display.date(store.now, format: "h:mm a")).font(.system(size: 22, weight: .medium, design: .monospaced)).monospacedDigit()
                    Text("ASIA / KOLKATA").font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(1.5).foregroundStyle(.secondary)
                }
            }
            if store.showBreak { BreakBanner() }
            HStack(alignment: .top, spacing: 20) {
                CurrentActivityCard().frame(maxWidth: .infinity)
                DailyProgressCard().frame(width: 280)
            }
            HStack(alignment: .top, spacing: 20) {
                VStack(spacing: 20) {
                    PrioritiesCard()
                    BHELSubjectCard()
                }.frame(maxWidth: .infinity)
                CompactTimerCard().frame(width: 280)
            }
            TodaySchedule()
            Text("Consistency compounds.").font(.system(size: 12)).foregroundStyle(.tertiary).frame(maxWidth: .infinity).padding(.top, 4)
        }
    }
}
struct CurrentActivityCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            HStack {
                Circle().fill(Theme.accent).frame(width: 6, height: 6)
                Eyebrow("Currently")
                Spacer()
                if let current = store.current {
                    Text(current.activity.kind.label).font(.system(size: 11)).foregroundStyle(Theme.accent)
                }
            }
            if let current = store.current {
                VStack(alignment: .leading, spacing: 10) {
                    Text(current.activity.name).font(.system(size: 30, weight: .medium)).tracking(-0.8).fixedSize(horizontal: false, vertical: true)
                    Text("\(ScheduleEngine.time(current.start)) – \(ScheduleEngine.time(current.end))").font(.system(size: 13)).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(ScheduleEngine.countdown(current.end.timeIntervalSince(store.now)))
                        .font(.system(size: 46, weight: .light, design: .monospaced)).monospacedDigit().foregroundStyle(Theme.accent)
                        .contentTransition(.numericText(countsDown: true)).accessibilityLabel("Time remaining \(ScheduleEngine.countdown(current.end.timeIntervalSince(store.now)))")
                    Text("REMAINING IN THIS BLOCK").font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(1.6).foregroundStyle(.secondary)
                }.padding(.vertical, 6)
                HStack {
                    Text("Your call. Mark how it went.").font(.system(size: 12)).foregroundStyle(.secondary)
                    Spacer()
                    CompletionPicker(activity: current.activity, date: current.start)
                }
            } else {
                Text("A little breathing room.").font(.system(size: 30, weight: .medium))
                Text("No activity is scheduled right now. Enjoy the space, or choose a focus session.").foregroundStyle(.secondary)
            }
            Divider().overlay(Theme.border)
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Next up")
                    Text(store.next?.activity.name ?? "Your schedule is clear").font(.system(size: 14, weight: .medium))
                }
                Spacer()
                if let next = store.next {
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(ScheduleEngine.time(next.start)).font(.system(size: 13, weight: .medium))
                        Text("in \(ScheduleEngine.countdown(next.start.timeIntervalSince(store.now)))").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).monospacedDigit()
                        if ScheduleEngine.dayKey(next.start) != store.todayKey { Text(Display.date(next.start, format: "EEE, MMM d")).font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
        }
    }
}
struct DailyProgressCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            Eyebrow("Today's rhythm")
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int((store.today.progress * 100).rounded()))").font(.system(size: 46, weight: .light)).monospacedDigit()
                Text("%").font(.system(size: 20)).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "chart.bar.xaxis").foregroundStyle(Theme.accent)
            }
            ProgressView(value: store.today.progress).tint(Theme.accent)
            VStack(spacing: 14) {
                metric("Activities completed", "\(store.today.completed) / \(store.today.activities.count)")
                metric("Scheduled study", "\(Display.hours(store.today.studyHours * 3600)) h")
                metric("Actual focus", Display.focus(store.today.focusSeconds))
            }
            Text("Partial = 50% credit. Nothing is marked automatically.").font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    func metric(_ label: String, _ value: String) -> some View {
        HStack { Text(label).foregroundStyle(.secondary); Spacer(); Text(value).fontWeight(.medium).monospacedDigit() }.font(.system(size: 12))
    }
}
struct BreakBanner: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "cup.and.saucer").font(.title2).foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text("Time to step away. You've earned a break.").font(.system(size: 14, weight: .medium))
                Text("A short pause is part of the plan.").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Snooze 5 min") { store.snooze(minutes: 5) }
            Button("10 min") { store.snooze(minutes: 10) }
        }.padding(18).background(Theme.accent.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.accent.opacity(0.2)))
    }
}
struct PrioritiesCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            HStack { Eyebrow("Daily priorities"); Spacer(); Button { store.addPriority() } label: { Image(systemName: "plus") }.buttonStyle(.plain).help("Add priority") }
            ForEach(store.today.priorities) { priority in
                HStack(spacing: 12) {
                    Button { store.togglePriority(priority.id) } label: {
                        Image(systemName: priority.done ? "checkmark.circle.fill" : "circle").foregroundStyle(priority.done ? Theme.accent : Color.secondary).font(.system(size: 18))
                    }.buttonStyle(.plain).accessibilityLabel(priority.done ? "Reopen priority" : "Complete priority")
                    TextField("Add a priority…", text: Binding(get: { store.today.priorities.first { $0.id == priority.id }?.title ?? "" }, set: { store.priorityTitle(priority.id, title: $0) }))
                        .textFieldStyle(.plain).font(.system(size: 13)).strikethrough(priority.done).foregroundStyle(priority.done ? .secondary : .primary)
                    Button { store.removePriority(priority.id) } label: { Image(systemName: "minus.circle").foregroundStyle(.tertiary) }.buttonStyle(.plain).help("Remove priority")
                }
            }
        }
    }
}
struct BHELSubjectCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            HStack {
                Image(systemName: "book.closed").foregroundStyle(Theme.accent)
                Eyebrow("BHEL · today's subject")
                Spacer()
                if store.state.weakSubjects.contains(store.subject) { Text("Needs attention").font(.caption).foregroundStyle(Theme.accent) }
            }
            Text(store.subject).font(.system(size: 17, weight: .medium)).fixedSize(horizontal: false, vertical: true)
            Text("Your provisional study rotation · not an official syllabus").font(.system(size: 11)).foregroundStyle(.secondary)
        }
    }
}
struct CompactTimerCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            Eyebrow(store.state.timer.phase == .focus ? "Focus session" : "Rest session")
            Text(ScheduleEngine.countdown(store.state.timer.remaining)).font(.system(size: 31, weight: .light, design: .monospaced)).monospacedDigit()
            HStack {
                Button(store.state.timer.running ? "Pause" : (store.state.timer.remaining == 0 ? "Finished" : "Start / resume")) {
                    if store.state.timer.running { store.pauseTimer() } else { store.startTimer() }
                }.buttonStyle(AccentButton()).disabled(store.state.timer.remaining == 0)
                Button { store.stopTimer() } label: { Image(systemName: "stop.fill") }.help("Stop and save focus time")
            }
            if store.state.timer.remaining == 0 { Button("Prepare \(store.state.timer.phase == .focus ? "break" : "focus")") { store.nextTimerPhase() } }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow("Next break")
                if let nextBreak = store.nextBreak {
                    Text(ScheduleEngine.time(nextBreak.start)).font(.system(size: 18, weight: .medium))
                    Text("in \(ScheduleEngine.countdown(nextBreak.start.timeIntervalSince(store.now)))").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).monospacedDigit()
                } else { Text("No upcoming break scheduled").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }
}
struct TodaySchedule: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        Panel {
            HStack { Eyebrow("The shape of your day"); Spacer(); Text("\(store.today.activities.count) activities").font(.caption).foregroundStyle(.secondary) }
            VStack(spacing: 0) {
                ForEach(store.today.activities) { activity in
                    ScheduleRow(activity: activity)
                    if activity.id != store.today.activities.last?.id { Divider().opacity(0.5) }
                }
            }
        }
    }
}
struct ScheduleRow: View {
    @EnvironmentObject var store: AppStore
    var activity: Activity
    var isCurrent: Bool { store.current?.activity.id == activity.id && ScheduleEngine.dayKey(store.current!.start) == store.todayKey }
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 2).fill(isCurrent ? Theme.accent : .clear).frame(width: 3, height: 25)
            Text(ScheduleEngine.clock(activity.start)).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).frame(width: 78, alignment: .leading)
            Image(systemName: activity.kind.symbol).foregroundStyle(isCurrent ? Theme.accent : Color.secondary).frame(width: 20)
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.name).font(.system(size: 13, weight: isCurrent ? .semibold : .regular))
                Text("until \(ScheduleEngine.clock(activity.end))\(activity.end <= activity.start ? " · next day" : "")").font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if isCurrent { Text("NOW").font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(Theme.accent) }
            CompletionPicker(activity: activity, date: store.now)
        }.padding(.vertical, 12).padding(.trailing, 4)
            .background(isCurrent ? Theme.accent.opacity(0.035) : .clear, in: RoundedRectangle(cornerRadius: 6))
    }
}
