//
//  GameRulesATests.swift
//  PagertronTests
//

import Testing
import Foundation
@testable import Pagertron

struct GameRulesATests {
    @Test func livesRespawnAndCap() {
        #expect(GameRules.startingLives == 3)
        #expect(GameRules.survivesHit(3))
        #expect(GameRules.livesAfterHit(3) == 2)
        #expect(GameRules.survivesHit(2))
        #expect(!GameRules.survivesHit(1))
        #expect(GameRules.livesAfterHit(1) == 0)
        #expect(GameRules.respawnInvulnerability == 2)
        #expect(GameRules.livesAfterBug(4) == 5)
        #expect(GameRules.livesAfterBug(5) == 5)
        #expect(GameRules.livesAfterBug(1) == 2)
    }

    @Test func weaponUpgradeDoublesFireRateForTenKills() {
        #expect(!GameRules.shouldStartWeaponUpgrade(killCount: 9, alreadyUpgraded: false))
        #expect(GameRules.shouldStartWeaponUpgrade(killCount: 10, alreadyUpgraded: false))
        #expect(GameRules.shouldStartWeaponUpgrade(killCount: 20, alreadyUpgraded: false))
        #expect(!GameRules.shouldStartWeaponUpgrade(killCount: 20, alreadyUpgraded: true))
        #expect(GameRules.shotInterval(upgraded: false) == 0.12)
        #expect(GameRules.shotInterval(upgraded: true) == 0.06)

        let ticking = GameRules.weaponTick(upgraded: true, remaining: 1.5, delta: 0.5)
        #expect(ticking.upgraded)
        #expect(ticking.remaining == 1)
        let expired = GameRules.weaponTick(upgraded: true, remaining: 0.05, delta: 0.1)
        #expect(!expired.upgraded)
        #expect(expired.remaining == 0)
        let idle = GameRules.weaponTick(upgraded: false, remaining: 4, delta: 1)
        #expect(!idle.upgraded)
    }

    @Test func konamiSwipesFeedTheExistingCode() {
        #expect(GameRules.konamiInput(dx: 0, dy: -50) == "ArrowUp")
        #expect(GameRules.konamiInput(dx: 0, dy: 50) == "ArrowDown")
        #expect(GameRules.konamiInput(dx: -50, dy: 0) == "ArrowLeft")
        #expect(GameRules.konamiInput(dx: 50, dy: 4) == "ArrowRight")
        #expect(GameRules.konamiInput(dx: 8, dy: -8) == nil)

        var buffer: [String] = []
        var activated = false
        for input in GameRules.konamiCode {
            let step = GameRules.konamiProgress(buffer + [input])
            buffer = step.buffer
            activated = step.activated
        }
        #expect(activated)
        #expect(buffer.isEmpty)

        let prefixed = GameRules.konamiProgress(["ArrowLeft"] + GameRules.konamiCode)
        #expect(prefixed.activated)

        let partial = GameRules.konamiProgress(["ArrowUp", "ArrowDown"])
        #expect(!partial.activated)
        #expect(partial.buffer == ["ArrowUp", "ArrowDown"])
    }

    @Test func highScoreTableKeepsTheTopTen() {
        #expect(HighScoreBoard.normalizedInitials("zz") == "ZZA")
        #expect(HighScoreBoard.normalizedInitials("ab") == "ABA")
        #expect(HighScoreBoard.normalizedInitials("!!!") == "AAA")
        #expect(!HighScoreBoard.qualifies(0, in: []))
        #expect(HighScoreBoard.qualifies(1, in: []))

        let existing = (1...10).map { index in
            HighScoreEntry(initials: "AAA", score: index * 10, date: Date(timeIntervalSince1970: Double(index)))
        }
        #expect(!HighScoreBoard.qualifies(10, in: existing))
        #expect(HighScoreBoard.qualifies(110, in: existing))

        let inserted = HighScoreBoard.insert(HighScoreEntry(initials: "zz", score: 1000), into: existing)
        #expect(inserted.count == 10)
        #expect(inserted[0].initials == "ZZA")
        #expect(inserted[0].score == 1000)
        #expect(inserted.last?.score == 20)

        let rejected = HighScoreBoard.insert(HighScoreEntry(initials: "BOB", score: 10), into: existing)
        #expect(rejected == existing.sorted { $0.score > $1.score })
    }

    @Test func highScoresRoundTripThroughDefaults() {
        let defaults = UserDefaults(suiteName: "pagertron.tests.\(UUID().uuidString)")!
        let entries = [
            HighScoreEntry(initials: "TOM", score: 50, date: Date(timeIntervalSince1970: 10))
        ]
        HighScoreBoard.save(entries, to: defaults)
        #expect(HighScoreBoard.load(from: defaults) == entries)
    }
}
