//
//  GameCenterClient.swift
//  Pagertron
//

import Foundation
import GameKit

enum GameCenterIDs {
    static let leaderboard = "tomwentworth.Pagertron.highscore"
    static let squashed100 = "tomwentworth.Pagertron.squashed100"
    static let survivedWeekend = "tomwentworth.Pagertron.survivedWeekend"
    static let reachedSEV1 = "tomwentworth.Pagertron.reachedSEV1"
    static let firstRollback = "tomwentworth.Pagertron.firstRollback"
}

enum GameCenterGate {
    static func shouldSubmit(authenticated: Bool, score: Int) -> Bool {
        authenticated && score > 0
    }
}

enum GameCenterClient {
    static func start() {
        GKLocalPlayer.local.authenticateHandler = { _, _ in }
    }

    static func submit(score: Int) {
        guard GameCenterGate.shouldSubmit(authenticated: GKLocalPlayer.local.isAuthenticated, score: score) else { return }
        GKLeaderboard.submitScore(
            score,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [GameCenterIDs.leaderboard]
        ) { _ in }
    }

    static func unlock(_ identifier: String) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        let achievement = GKAchievement(identifier: identifier)
        achievement.percentComplete = 100
        achievement.showsCompletionBanner = true
        GKAchievement.report([achievement]) { _ in }
    }
}
