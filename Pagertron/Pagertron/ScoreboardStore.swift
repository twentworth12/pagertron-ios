//
//  ScoreboardStore.swift
//  Pagertron
//
//  Shared with the widget through the App Group. Foundation only.
//

import Foundation

struct ScoreboardState: Codable, Equatable {
    var bestScore: Int = 0
    var streak: Int = 0
    var lastPlayedDay: String = ""
}

enum ScoreboardStore {
    static let suiteName = "group.tomwentworth.Pagertron"
    static let defaultsKey = "pagertron.scoreboard"

    static func defaults() -> UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    static func dayString(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func record(score: Int, on day: Date, calendar: Calendar = .current, existing: ScoreboardState) -> ScoreboardState {
        let today = dayString(day, calendar: calendar)
        let streak: Int
        if existing.lastPlayedDay == today {
            streak = max(existing.streak, 1)
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: day)),
                  dayString(yesterday, calendar: calendar) == existing.lastPlayedDay {
            streak = existing.streak + 1
        } else {
            streak = 1
        }
        return ScoreboardState(
            bestScore: max(existing.bestScore, max(0, score)),
            streak: streak,
            lastPlayedDay: today
        )
    }

    static func load(from defaults: UserDefaults = defaults()) -> ScoreboardState {
        guard let data = defaults.data(forKey: defaultsKey),
              let state = try? JSONDecoder().decode(ScoreboardState.self, from: data) else { return ScoreboardState() }
        return state
    }

    static func save(_ state: ScoreboardState, to defaults: UserDefaults = defaults()) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: defaultsKey)
    }

    static func recordAndSave(score: Int, on day: Date = Date()) {
        let defaults = defaults()
        save(record(score: score, on: day, existing: load(from: defaults)), to: defaults)
    }
}
