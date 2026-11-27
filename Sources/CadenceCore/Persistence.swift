import Foundation

public final class Repository {
    public let url: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    public init(directory: URL) {
        url = directory.appendingPathComponent("cadence.json")
        encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]; encoder.dateEncodingStrategy = .millisecondsSince1970
        decoder = JSONDecoder(); decoder.dateDecodingStrategy = .millisecondsSince1970
    }
    public func load() throws -> AppState {
        guard FileManager.default.fileExists(atPath: url.path) else { return AppState() }
        let state = try decoder.decode(AppState.self, from: Data(contentsOf: url))
        guard state.version == 1 else { throw CocoaError(.coderReadCorrupt) }
        if ScheduleEngine.validate(state.settings) != nil { throw CocoaError(.coderReadCorrupt) }
        guard (1...720).contains(state.timer.focusMinutes), (1...180).contains(state.timer.breakMinutes), state.timer.remaining.isFinite, (0...86400).contains(state.timer.remaining), !state.timer.running || state.timer.lastUpdate != nil,
              state.settings.gamingDays.isSubset(of: Set(1...7)),
              state.days.values.allSatisfy({ $0.focusSeconds.isFinite && $0.focusSeconds >= 0 }),
              state.study.allSatisfy({ $0.score.isFinite && $0.total.isFinite && $0.score >= 0 && $0.total >= $0.score }) else { throw CocoaError(.coderReadCorrupt) }
        return state
    }
    public func save(_ state: AppState) throws {
        let data = try encoder.encode(state)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: url.path) {
            let previous = try Data(contentsOf: url)
            try previous.write(to: url.appendingPathExtension("backup"), options: .atomic)
        }
        try data.write(to: url, options: .atomic)
    }
}
