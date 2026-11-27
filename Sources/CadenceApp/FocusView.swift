import SwiftUI
import CadenceCore

struct FocusPage: View {
    @EnvironmentObject var store: AppStore
    @State private var focus = 25
    @State private var rest = 5
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageHeader(title: "One thing at a time.", subtitle: "Track the work you actually do. Breaks start only when you choose.")
            Panel {
                HStack { Eyebrow(store.state.timer.phase == .focus ? "Focus" : "Break"); Spacer(); Text(store.state.timer.running ? "RUNNING" : "PAUSED / READY").font(.system(size: 10, design: .monospaced)).foregroundStyle(Theme.accent) }
                Text(ScheduleEngine.countdown(store.state.timer.remaining)).font(.system(size: 86, weight: .ultraLight, design: .monospaced)).monospacedDigit().frame(maxWidth: .infinity).padding(.vertical, 20)
                HStack(spacing: 14) {
                    Spacer()
                    Button(store.state.timer.running ? "Pause" : "Start / resume") {
                        if store.state.timer.running { store.pauseTimer() } else { store.startTimer() }
                    }.buttonStyle(AccentButton()).disabled(store.state.timer.remaining == 0)
                    Button("Stop") { store.stopTimer() }
                    Button("Reset") { store.resetTimer() }
                    Button(store.state.timer.phase == .focus ? "Prepare break" : "Prepare focus") { store.nextTimerPhase() }
                    Spacer()
                }
                Text("\(Display.focus(store.today.focusSeconds)) of actual focus today").font(.system(size: 12)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
            }
            HStack(alignment: .top, spacing: 20) {
                Panel {
                    Eyebrow("Find your pace")
                    HStack {
                        preset(25, 5, "Classic")
                        preset(50, 10, "Extended")
                        preset(90, 15, "Deep work")
                    }
                    Divider()
                    HStack {
                        Stepper("Focus: \(focus) min", value: $focus, in: 1...720).frame(width: 180)
                        Stepper("Break: \(rest) min", value: $rest, in: 1...180).frame(width: 180)
                    }
                    Button("Apply custom durations") { store.configureTimer(focus: focus, rest: rest) }
                    Text("Changing durations or presets saves elapsed focus and resets the timer.").font(.caption).foregroundStyle(.secondary)
                }
                Panel {
                    Eyebrow("Prefer an uninterrupted block?")
                    Text("Work with your timetable.").font(.system(size: 20, weight: .medium))
                    Text("Run a single session until the current block ends, with no Pomodoro interruptions.").font(.system(size: 13)).foregroundStyle(.secondary)
                    Button("Focus until block ends") { store.followCurrentBlock() }.disabled(store.current == nil || [.sleep, .windDown, .rest, .meal].contains(store.current?.activity.kind ?? .sleep))
                    Text("Your timer pauses when this Mac sleeps. No session starts another automatically.").font(.caption).foregroundStyle(.secondary)
                }
            }
        }.onAppear { focus = store.state.timer.focusMinutes; rest = store.state.timer.breakMinutes }
    }
    func preset(_ minutes: Int, _ breakMinutes: Int, _ name: String) -> some View {
        Button { store.configureTimer(focus: minutes, rest: breakMinutes); focus = minutes; rest = breakMinutes } label: {
            VStack(spacing: 8) { Text("\(minutes) / \(breakMinutes)").font(.system(size: 17, weight: .medium, design: .monospaced)); Text(name).font(.caption).foregroundStyle(.secondary) }.padding(10).frame(maxWidth: .infinity)
        }.buttonStyle(.bordered)
    }
}
