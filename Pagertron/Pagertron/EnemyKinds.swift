//
//  EnemyKinds.swift
//  Pagertron
//

import CoreGraphics
import Foundation

enum PagerKind: Equatable {
    case standard
    case vibrating
    case silent
    case mini
    case boss

    var hits: Int { self == .boss ? 6 : 1 }

    var score: Int {
        switch self {
        case .boss: return 1000
        case .mini: return 50
        default: return 100
        }
    }
}

enum EnemyRules {
    static func silentOpacity(distance: CGFloat) -> Double {
        distance < 140 ? 0.9 : 0.12
    }

    static func dashVelocity(from origin: CGPoint, to target: CGPoint, speed: CGFloat = 220) -> CGPoint {
        let dx = target.x - origin.x
        let dy = target.y - origin.y
        let length = hypot(dx, dy)
        guard length > 0 else { return .zero }
        return CGPoint(x: dx / length * speed, y: dy / length * speed)
    }

    static func hitsAfterShot(_ hits: Int) -> Int {
        max(0, hits - 1)
    }

    static func isBossLevel(_ level: Int) -> Bool {
        level > 0 && level.isMultiple(of: 5)
    }

    /// Finite storm waves so a level can still end.
    static func stormWaves(forLevel level: Int) -> Int {
        guard level >= 4 else { return 0 }
        return min(3, 1 + level / 4)
    }

    static func roster(level: Int, count: Int) -> [PagerKind] {
        var kinds: [PagerKind] = []
        if isBossLevel(level) { kinds.append(.boss) }
        if level >= 2 { kinds.append(.vibrating) }
        if level >= 3 { kinds.append(.silent) }
        while kinds.count < count { kinds.append(.standard) }
        return kinds
    }
}
