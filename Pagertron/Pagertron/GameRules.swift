//
//  GameRules.swift
//  Pagertron
//
//  Pure game rules so the view model and the tests share one definition.
//

import CoreGraphics
import Foundation

enum GameRules {
    static let startingLives = 3
    static let maxLives = 5
    static let respawnInvulnerability = 2.0

    static let weaponKillInterval = 10
    static let weaponDuration = 10.0
    static let baseShotInterval = 0.12

    static let konamiCode = [
        "ArrowUp", "ArrowUp", "ArrowDown", "ArrowDown",
        "ArrowLeft", "ArrowRight", "ArrowLeft", "ArrowRight"
    ]

    static func livesAfterHit(_ lives: Int) -> Int {
        max(0, lives - 1)
    }

    /// A hit with more than one life left respawns. The last life ends the run.
    static func survivesHit(_ lives: Int) -> Bool {
        lives > 1
    }

    static func livesAfterBug(_ lives: Int) -> Int {
        min(maxLives, max(0, lives) + 1)
    }

    static func shotInterval(upgraded: Bool) -> Double {
        upgraded ? baseShotInterval / 2 : baseShotInterval
    }

    static func shouldStartWeaponUpgrade(killCount: Int, alreadyUpgraded: Bool) -> Bool {
        killCount > 0 && killCount.isMultiple(of: weaponKillInterval) && !alreadyUpgraded
    }

    static func weaponTick(upgraded: Bool, remaining: Double, delta: Double) -> (upgraded: Bool, remaining: Double) {
        guard upgraded else { return (false, 0) }
        let left = remaining - delta
        if left <= 0 { return (false, 0) }
        return (true, left)
    }

    static func konamiProgress(_ input: [String]) -> (buffer: [String], activated: Bool) {
        var next = input
        if next.count > konamiCode.count {
            next.removeFirst(next.count - konamiCode.count)
        }
        let activated = next == konamiCode
        return (activated ? [] : next, activated)
    }

    /// Title-screen swipe. Positive y is downward, matching a finger drag.
    static func konamiInput(dx: CGFloat, dy: CGFloat) -> String? {
        guard hypot(dx, dy) > 36 else { return nil }
        if abs(dx) > abs(dy) {
            return dx > 0 ? "ArrowRight" : "ArrowLeft"
        }
        return dy > 0 ? "ArrowDown" : "ArrowUp"
    }
}
