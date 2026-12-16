//
//  HighScoreBoard.swift
//  Pagertron
//

import Foundation

struct HighScoreEntry: Codable, Equatable, Identifiable {
    var id: UUID
    var initials: String
    var score: Int
    var date: Date

    init(id: UUID = UUID(), initials: String, score: Int, date: Date = Date()) {
        self.id = id
        self.initials = HighScoreBoard.normalizedInitials(initials)
        self.score = score
        self.date = date
    }
}

enum HighScoreBoard {
    static let limit = 10
    static let defaultsKey = "pagertron.highscores"

    static func normalizedInitials(_ raw: String) -> String {
        let letters = raw.uppercased().filter(\.isLetter)
        return String((letters + "AAA").prefix(3))
    }

    static func qualifies(_ score: Int, in entries: [HighScoreEntry]) -> Bool {
        guard score > 0 else { return false }
        guard entries.count >= limit else { return true }
        let lowest = entries.map(\.score).min() ?? 0
        return score > lowest
    }

    static func insert(_ entry: HighScoreEntry, into entries: [HighScoreEntry]) -> [HighScoreEntry] {
        guard qualifies(entry.score, in: entries) else { return entries }
        return Array((entries + [entry]).sorted { $0.score > $1.score }.prefix(limit))
    }

    static func load(from defaults: UserDefaults = .standard) -> [HighScoreEntry] {
        guard let data = defaults.data(forKey: defaultsKey),
              let entries = try? JSONDecoder().decode([HighScoreEntry].self, from: data) else { return [] }
        return entries.sorted { $0.score > $1.score }
    }

    static func save(_ entries: [HighScoreEntry], to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: defaultsKey)
    }
}
