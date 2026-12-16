//
//  GameRulesCTests.swift
//  PagertronTests
//

import Testing
import CoreGraphics
import Foundation
@testable import Pagertron

struct GameRulesCTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    @Test func bossHitsStormsAndSilentPagers() {
        #expect(EnemyRules.hitsAfterShot(6) == 5)
        #expect(EnemyRules.hitsAfterShot(1) == 0)
        #expect(PagerKind.boss.hits == 6)
        #expect(PagerKind.boss.score == 1000)
        #expect(EnemyRules.isBossLevel(5))
        #expect(EnemyRules.isBossLevel(10))
        #expect(!EnemyRules.isBossLevel(4))
        #expect(EnemyRules.stormWaves(forLevel: 3) == 0)
        #expect(EnemyRules.stormWaves(forLevel: 4) == 2)
        #expect(EnemyRules.stormWaves(forLevel: 12) == 3)

        let roster = EnemyRules.roster(level: 5, count: 5)
        #expect(roster.first == .boss)
        #expect(roster.contains(.vibrating))
        #expect(roster.contains(.silent))
        #expect(roster.count == 5)

        #expect(EnemyRules.silentOpacity(distance: 40) == 0.9)
        #expect(EnemyRules.silentOpacity(distance: 200) == 0.12)
        let dash = EnemyRules.dashVelocity(from: .zero, to: CGPoint(x: 100, y: 0))
        #expect(dash.x == 220)
        #expect(dash.y == 0)
    }

    @Test func streakAndBestScore() {
        let calendar = calendar
        let today = Date(timeIntervalSince1970: 1_700_000_000)
        let first = ScoreboardStore.record(score: 40, on: today, calendar: calendar, existing: ScoreboardState())
        #expect(first.bestScore == 40)
        #expect(first.streak == 1)

        let sameDay = ScoreboardStore.record(score: 10, on: today, calendar: calendar, existing: first)
        #expect(sameDay.bestScore == 40)
        #expect(sameDay.streak == 1)

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: today))!
        let next = ScoreboardStore.record(score: 80, on: tomorrow, calendar: calendar, existing: sameDay)
        #expect(next.bestScore == 80)
        #expect(next.streak == 2)

        let later = calendar.date(byAdding: .day, value: 5, to: tomorrow)!
        let reset = ScoreboardStore.record(score: 5, on: later, calendar: calendar, existing: next)
        #expect(reset.streak == 1)
        #expect(reset.bestScore == 80)
    }

    @Test func gameCenterSubmitsOnlyWhenSignedIn() {
        #expect(!GameCenterGate.shouldSubmit(authenticated: false, score: 100))
        #expect(!GameCenterGate.shouldSubmit(authenticated: true, score: 0))
        #expect(GameCenterGate.shouldSubmit(authenticated: true, score: 10))
        #expect(GameCenterIDs.leaderboard == "tomwentworth.Pagertron.highscore")
        #expect(GameCenterIDs.squashed100 == "tomwentworth.Pagertron.squashed100")
        #expect(GameCenterIDs.survivedWeekend == "tomwentworth.Pagertron.survivedWeekend")
        #expect(GameCenterIDs.reachedSEV1 == "tomwentworth.Pagertron.reachedSEV1")
        #expect(GameCenterIDs.firstRollback == "tomwentworth.Pagertron.firstRollback")
        #expect(ScoreboardStore.suiteName == "group.tomwentworth.Pagertron")
    }
}
