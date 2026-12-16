//
//  PagertronWidget.swift
//  PagertronWidget
//

import SwiftUI
import WidgetKit

struct ScoreEntry: TimelineEntry {
    var date: Date
    var state: ScoreboardState
}

struct ScoreProvider: TimelineProvider {
    func placeholder(in context: Context) -> ScoreEntry {
        ScoreEntry(date: Date(), state: ScoreboardState(bestScore: 0, streak: 0, lastPlayedDay: ""))
    }

    func getSnapshot(in context: Context, completion: @escaping (ScoreEntry) -> Void) {
        completion(ScoreEntry(date: Date(), state: ScoreboardStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ScoreEntry>) -> Void) {
        let entry = ScoreEntry(date: Date(), state: ScoreboardStore.load())
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct PagertronWidgetView: View {
    var entry: ScoreEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Pagertron")
                .font(.headline)
                .foregroundStyle(Color(red: 0.949, green: 0.333, blue: 0.2))
            Text("Best \(entry.state.bestScore)")
                .font(.title2.bold())
            Text(entry.state.streak == 1 ? "1 day on call" : "\(entry.state.streak) days on call")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            Color(red: 0.05, green: 0.04, blue: 0.045)
        }
    }
}

struct PagertronWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PagertronStatus", provider: ScoreProvider()) { entry in
            PagertronWidgetView(entry: entry)
        }
        .configurationDisplayName("Pagertron")
        .description("Best score and on-call streak.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PagertronWidgetBundle: WidgetBundle {
    var body: some Widget {
        PagertronWidget()
    }
}
