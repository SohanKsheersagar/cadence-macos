import SwiftUI
import CadenceCore

struct StudyPage: View {
    @EnvironmentObject var store: AppStore
    @State private var kind: StudyEntryKind = .topic
    @State private var add = false
    @State private var deleteID: String?
    var entries: [StudyEntry] { store.state.study.filter { $0.kind == kind } }
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            PageHeader(title: "Build understanding, daily.", subtitle: "BHEL Engineer Trainee · Your provisional study plan, not an official syllabus.")
            BHELSubjectCard()
            Panel {
                HStack {
                    Picker("Section", selection: $kind) { ForEach(StudyEntryKind.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented).frame(maxWidth: 520)
                    Spacer()
                    Button { add = true } label: { Label("Add entry", systemImage: "plus") }.buttonStyle(AccentButton())
                }
                if entries.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "book.pages").font(.system(size: 30)).foregroundStyle(Theme.accent)
                        Text("A little progress starts here.").font(.headline)
                        Text("Add a topic, practice result, mock score, or lesson from a mistake.").font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity).padding(35)
                }
                ForEach(entries) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        if kind == .topic || kind == .error {
                            Button { store.toggleStudy(entry.id) } label: { Image(systemName: entry.done ? "checkmark.circle.fill" : "circle").foregroundStyle(entry.done ? Theme.accent : .secondary) }.buttonStyle(.plain).help(kind == .topic ? "Toggle topic completion" : "Toggle error resolved")
                        }
                        VStack(alignment: .leading, spacing: 7) {
                            Text(entry.title).font(.system(size: 14, weight: .medium)).strikethrough(entry.done)
                            Text(entry.subject + " · " + Display.date(entry.date, format: "MMM d, yyyy")).font(.system(size: 11)).foregroundStyle(.secondary)
                            if !entry.notes.isEmpty { Text(entry.notes).font(.system(size: 12)).foregroundStyle(.secondary).textSelection(.enabled) }
                        }
                        Spacer()
                        if kind == .mcq || kind == .mock {
                            VStack(alignment: .trailing, spacing: 5) {
                                Text("\(entry.score.formatted()) / \(entry.total.formatted())").monospacedDigit()
                                Text("\(Int((entry.score / max(1, entry.total) * 100).rounded()))%").font(.caption).foregroundStyle(Theme.accent)
                            }
                        }
                        Button { deleteID = entry.id } label: { Image(systemName: "trash").foregroundStyle(.secondary) }.buttonStyle(.plain).help("Delete entry")
                    }.padding(.vertical, 9)
                    Divider()
                }
            }
            Panel {
                Eyebrow("Weekly rotation & weak subjects")
                Text("Flag a subject to give it extra attention during revision.").font(.caption).foregroundStyle(.secondary)
                ForEach(Array(Defaults.subjects.enumerated()), id: \.offset) { index, subject in
                    HStack {
                        Text(["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"][index]).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).frame(width: 44, alignment: .leading)
                        Text(subject).font(.system(size: 12))
                        Spacer()
                        Toggle("Needs attention", isOn: Binding(get: { store.state.weakSubjects.contains(subject) }, set: { _ in store.toggleWeak(subject) })).toggleStyle(.checkbox).font(.caption)
                    }.padding(.vertical, 4)
                }
            }
        }.sheet(isPresented: $add) { StudyEntryEditor(initialKind: kind).environmentObject(store) }
            .alert("Delete this study entry?", isPresented: Binding(get: { deleteID != nil }, set: { if !$0 { deleteID = nil } })) {
                Button("Delete", role: .destructive) { if let id = deleteID { store.removeStudy(id) }; deleteID = nil }
                Button("Cancel", role: .cancel) { deleteID = nil }
            } message: { Text("This removes the entry from your study log.") }
    }
}
struct StudyEntryEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var initialKind: StudyEntryKind
    @State private var kind: StudyEntryKind = .topic
    @State private var subject = Defaults.subjects[0]
    @State private var title = ""
    @State private var notes = ""
    @State private var score = ""
    @State private var total = ""
    var scored: Bool { kind == .mcq || kind == .mock }
    var valid: Bool {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard scored else { return true }
        guard let s = Double(score), let t = Double(total), s.isFinite, t.isFinite, s >= 0, t > 0, s <= t else { return false }
        return kind != .mcq || (s.rounded() == s && t.rounded() == t)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            PageHeader(title: "Capture your progress.", subtitle: "Small records make your next revision more useful.")
            Picker("Entry", selection: $kind) { ForEach(StudyEntryKind.allCases) { Text($0.label).tag($0) } }.pickerStyle(.segmented)
            Picker("Subject", selection: $subject) { ForEach(Defaults.subjects, id: \.self) { Text($0).tag($0) } }
            TextField(kind == .error ? "What went wrong?" : "Topic or session title", text: $title).textFieldStyle(.roundedBorder)
            if scored {
                HStack { TextField(kind == .mcq ? "Correct answers" : "Score", text: $score); Text("/"); TextField(kind == .mcq ? "Questions attempted" : "Maximum score", text: $total) }.textFieldStyle(.roundedBorder)
                Text("Enter a score from 0 to the total. MCQ counts must be whole numbers.").font(.caption).foregroundStyle(.secondary)
            }
            Text(kind == .error ? "Correct reasoning / what to remember" : "Notes").font(.caption).foregroundStyle(.secondary)
            TextEditor(text: $notes).font(.system(size: 13)).frame(height: 120).padding(8).background(Theme.panel, in: RoundedRectangle(cornerRadius: 8))
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save entry") {
                    store.addStudy(StudyEntry(kind: kind, subject: subject, title: title.trimmingCharacters(in: .whitespacesAndNewlines), notes: notes, score: scored ? Double(score)! : 0, total: scored ? Double(total)! : 0)); dismiss()
                }.buttonStyle(AccentButton()).disabled(!valid).keyboardShortcut(.defaultAction)
            }
        }.padding(28).frame(width: 660).background(Theme.background).preferredColorScheme(.dark)
            .onAppear { kind = initialKind; subject = store.subject }
    }
}
