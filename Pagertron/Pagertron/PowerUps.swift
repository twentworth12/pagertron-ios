//
//  PowerUps.swift
//  Pagertron
//
//  Rollback, feature flags, severity, and on-call shifts.
//

import CoreGraphics
import Foundation

enum FeatureFlag: String, CaseIterable, Equatable, Codable {
    case shieldEnabled = "shield_enabled"
    case slowPagers = "slow_pagers"
    case spreadShot = "spread_shot"
    case doublePoints = "double_points"

    var duration: TimeInterval { 8 }
    var title: String { rawValue }
}

enum Severity: String, Equatable {
    case sev4
    case sev3
    case sev2
    case sev1

    static func forLevel(_ level: Int) -> Severity {
        switch level {
        case ...3: return .sev4
        case 4...6: return .sev3
        case 7...9: return .sev2
        default: return .sev1
        }
    }

    var speedMultiplier: CGFloat {
        switch self {
        case .sev4: return 1
        case .sev3: return 1.15
        case .sev2: return 1.35
        case .sev1: return 1.6
        }
    }

    var banner: String {
        switch self {
        case .sev4: return "SEV4  Minor pager noise"
        case .sev3: return "SEV3  Pagers are escalating"
        case .sev2: return "SEV2  Customers can feel it"
        case .sev1: return "SEV1  All hands"
        }
    }
}

enum OnCallShift: String, CaseIterable, Equatable {
    case day
    case night
    case weekend

    var scoreMultiplier: Double { self == .weekend ? 1.5 : 1 }
    var speedMultiplier: CGFloat { self == .weekend ? 1.25 : 1 }
    var label: String {
        switch self {
        case .day: return "Day shift"
        case .night: return "Night shift"
        case .weekend: return "Weekend shift"
        }
    }
}

struct MotionSample: Equatable {
    var t: TimeInterval
    var player: CGPoint
    var velocity: CGPoint
    var rotation: Double
    var pagers: [UUID: CGPoint]
    var bug: CGPoint?
    var missiles: [UUID: CGPoint]
}

struct SnapshotRing: Equatable {
    var samples: [MotionSample] = []
    static let horizon: TimeInterval = 3.2

    mutating func record(_ sample: MotionSample) {
        samples.append(sample)
        let cutoff = sample.t - Self.horizon
        samples.removeAll { $0.t < cutoff }
    }

    /// The sample closest to `seconds` before `now`.
    func rewind(now: TimeInterval, seconds: TimeInterval = 3) -> MotionSample? {
        guard let first = samples.first else { return nil }
        let target = now - seconds
        return samples.dropFirst().reduce(first) { best, sample in
            abs(sample.t - target) < abs(best.t - target) ? sample : best
        }
    }
}

enum ShiftRules {
    static let slowPagerScale: CGFloat = 0.55
    static let rollbackOdds = 0.08
    static let flagOdds = 0.12
    static let rootCause = "pager fatigue"

    static func pagerSpeedScale(level: Int, shift: OnCallShift, slow: Bool) -> CGFloat {
        let severity = Severity.forLevel(level).speedMultiplier * shift.speedMultiplier
        return slow ? severity * slowPagerScale : severity
    }

    static func points(base: Int, double: Bool, shift: OnCallShift) -> Int {
        let scaled = Double(base) * (double ? 2 : 1) * shift.scoreMultiplier
        return Int(scaled.rounded())
    }

    static func tickFlags(_ flags: [FeatureFlag: Double], delta: Double) -> [FeatureFlag: Double] {
        var next: [FeatureFlag: Double] = [:]
        for (flag, remaining) in flags {
            let left = remaining - delta
            if left > 0 { next[flag] = left }
        }
        return next
    }

    static func shotDirections(facing: Double, spread: Bool) -> [Double] {
        spread ? [facing - 15, facing, facing + 15] : [facing]
    }
}

struct RunEvent: Equatable, Identifiable {
    var id = UUID()
    var time: TimeInterval
    var text: String
}
