//
//  GameRulesBTests.swift
//  PagertronTests
//

import Testing
import CoreGraphics
import Foundation
import SwiftUI
@testable import Pagertron

struct GameRulesBTests {
    private func sample(_ t: TimeInterval, x: CGFloat) -> MotionSample {
        MotionSample(
            t: t,
            player: CGPoint(x: x, y: 0),
            velocity: .zero,
            rotation: 0,
            pagers: [:],
            bug: nil,
            missiles: [:]
        )
    }

    @Test func rollbackUsesTheSampleFromAboutThreeSecondsAgo() {
        var ring = SnapshotRing()
        for t in [0.0, 1, 2, 3, 4, 5] {
            ring.record(sample(t, x: t))
        }
        #expect(ring.samples.map(\.t) == [2, 3, 4, 5])
        let restored = ring.rewind(now: 5, seconds: 3)
        #expect(restored?.t == 2)
        #expect(restored?.player.x == 2)
        #expect(SnapshotRing().rewind(now: 3) == nil)
    }

    @Test func flagsExpireAndSpreadFiresThreeWays() {
        let flags: [FeatureFlag: Double] = [.shieldEnabled: 0.2, .slowPagers: 3]
        let next = ShiftRules.tickFlags(flags, delta: 0.5)
        #expect(next[.shieldEnabled] == nil)
        #expect(next[.slowPagers] == 2.5)
        let spread = ShiftRules.shotDirections(facing: 90, spread: true)
        #expect(spread == [75, 90, 105])
        #expect(ShiftRules.shotDirections(facing: 10, spread: false) == [10])
    }

    @Test func severityAndShiftsChangeSpeedAndScore() {
        #expect(Severity.forLevel(1) == .sev4)
        #expect(Severity.forLevel(3) == .sev4)
        #expect(Severity.forLevel(4) == .sev3)
        #expect(Severity.forLevel(7) == .sev2)
        #expect(Severity.forLevel(10) == .sev1)
        #expect(Severity.forLevel(10).speedMultiplier > Severity.forLevel(1).speedMultiplier)

        let calm = ShiftRules.pagerSpeedScale(level: 1, shift: .day, slow: false)
        let night = ShiftRules.pagerSpeedScale(level: 1, shift: .night, slow: false)
        let weekend = ShiftRules.pagerSpeedScale(level: 1, shift: .weekend, slow: false)
        let slowed = ShiftRules.pagerSpeedScale(level: 1, shift: .day, slow: true)
        #expect(calm == 1)
        #expect(night == calm)
        #expect(weekend == 1.25)
        #expect(slowed == ShiftRules.slowPagerScale)

        #expect(ShiftRules.points(base: 100, double: false, shift: .day) == 100)
        #expect(ShiftRules.points(base: 100, double: true, shift: .day) == 200)
        #expect(ShiftRules.points(base: 100, double: true, shift: .weekend) == 300)
        #expect(OnCallShift.weekend.scoreMultiplier == 1.5)
        #expect(ShiftRules.rootCause == "pager fatigue")
    }

    @Test func statusBannerStaysOffTheHinge() {
        let size = CGSize(width: 800, height: 1000)
        let safe = EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20)
        let bookHinge = CGRect(x: 386, y: 0, width: 28, height: 1000)
        let book = PlayfieldLayout.bannerCenter(size: size, safe: safe, reserved: EdgeInsets(), fold: .book, hinge: bookHinge)
        #expect(book.x < bookHinge.minX)

        let laptopHinge = CGRect(x: 0, y: 486, width: 800, height: 28)
        let laptop = PlayfieldLayout.bannerCenter(size: size, safe: safe, reserved: EdgeInsets(), fold: .laptop, hinge: laptopHinge)
        #expect(laptop.y < laptopHinge.minY)
    }
}
