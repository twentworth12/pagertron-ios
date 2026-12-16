//
//  PagertronTests.swift
//  PagertronTests
//

import Testing
import SwiftUI
@testable import Pagertron

struct PagertronTests {
    private func insets(_ top: CGFloat = 0, _ leading: CGFloat = 0, _ bottom: CGFloat = 0, _ trailing: CGFloat = 0) -> EdgeInsets {
        EdgeInsets(top: top, leading: leading, bottom: bottom, trailing: trailing)
    }

    @Test func scalingKeepsRelativePosition() {
        let old = CGSize(width: 100, height: 200)
        let new = CGSize(width: 50, height: 400)
        let scaled = PlayfieldMath.scaled(CGPoint(x: 10, y: 20), from: old, to: new)
        #expect(scaled.x == 5)
        #expect(scaled.y == 40)

        let center = PlayfieldMath.scaled(CGPoint(x: old.width / 2, y: old.height / 2), from: old, to: new)
        #expect(center.x == new.width / 2)
        #expect(center.y == new.height / 2)
    }

    @Test func scalingWithoutAnOldSizeLeavesThePoint() {
        let point = CGPoint(x: 12, y: 34)
        let scaled = PlayfieldMath.scaled(point, from: .zero, to: CGSize(width: 200, height: 200))
        #expect(scaled == point)
    }

    @Test func rescaleIgnoresNoiseAndAMissingSize() {
        let base = CGSize(width: 200, height: 400)
        #expect(!PlayfieldMath.shouldRescale(from: .zero, to: base))
        #expect(!PlayfieldMath.shouldRescale(from: base, to: base))
        #expect(!PlayfieldMath.shouldRescale(from: base, to: CGSize(width: 200.5, height: 400)))
        #expect(PlayfieldMath.shouldRescale(from: base, to: CGSize(width: 202, height: 400)))
        #expect(PlayfieldMath.shouldRescale(from: base, to: CGSize(width: 200, height: 360)))
    }

    @Test @MainActor func resizeScalesEveryObjectAndIgnoresARepeat() {
        let model = GameViewModel()
        defer { model.stopGameLoop() }
        model.resizePlayfield(to: CGSize(width: 200, height: 400))
        #expect(model.playfield == CGSize(width: 200, height: 400))
        #expect(model.player.position == CGPoint(x: 100, y: 200))

        model.player.position = CGPoint(x: 50, y: 100)
        model.pagers = [Pager(position: CGPoint(x: 20, y: 40))]
        model.missiles = [Missile(position: CGPoint(x: 10, y: 10), direction: 0)]
        model.explosions = [Explosion(position: CGPoint(x: 30, y: 60))]
        model.floatingScores = [FloatingScore(score: 100, position: CGPoint(x: 40, y: 80))]
        model.bug = Bug(position: CGPoint(x: 60, y: 120))

        model.resizePlayfield(to: CGSize(width: 400, height: 200))

        #expect(model.player.position == CGPoint(x: 100, y: 50))
        #expect(model.pagers[0].position == CGPoint(x: 40, y: 20))
        #expect(model.missiles[0].position == CGPoint(x: 20, y: 5))
        #expect(model.explosions[0].position == CGPoint(x: 60, y: 30))
        #expect(model.floatingScores[0].position == CGPoint(x: 80, y: 40))
        #expect(model.bug?.position == CGPoint(x: 120, y: 60))

        model.resizePlayfield(to: CGSize(width: 400, height: 200))
        #expect(model.player.position == CGPoint(x: 100, y: 50))

        model.resizePlayfield(to: .zero)
        #expect(model.playfield == CGSize(width: 400, height: 200))
    }

    @Test func playfieldBoundsWrapCullAndBounce() {
        var player = Player(in: CGSize(width: 100, height: 80))
        player.position = CGPoint(x: -1, y: 90)
        player.update(deltaTime: 0, bounds: CGSize(width: 100, height: 80))
        #expect(player.position.x == 100)
        #expect(player.position.y == 0)

        let inside = Missile(position: CGPoint(x: 40, y: 40), direction: 90)
        #expect(!inside.shouldRemove(in: CGSize(width: 100, height: 100)))
        let escaped = Missile(position: CGPoint(x: 160, y: 40), direction: 90)
        #expect(escaped.shouldRemove(in: CGSize(width: 100, height: 100)))

        var bug = Bug(position: CGPoint(x: -5, y: 10))
        let speedX = bug.velocity.x
        bug.update(deltaTime: 0, bounds: CGSize(width: 200, height: 200))
        #expect(bug.position.x == 0)
        #expect(bug.velocity.x == -speedX)

        var cramped = Bug(position: .zero)
        let crampedSpeed = cramped.velocity.x
        cramped.update(deltaTime: 0, bounds: CGSize(width: 10, height: 10))
        #expect(cramped.velocity.x == crampedSpeed)
    }

    @Test func cameraAndHingePadding() {
        let size = CGSize(width: 200, height: 400)
        let none = ReservedRegionPadding.insets(size, insets(), [])
        #expect(none.top == 0 && none.bottom == 0 && none.leading == 0 && none.trailing == 0)

        let island = ReservedRegionPadding.insets(size, insets(20), [CGRect(x: 80, y: 0, width: 40, height: 50)])
        #expect(island.top == 30)
        #expect(island.leading == 0)

        let covered = ReservedRegionPadding.insets(size, insets(47), [CGRect(x: 80, y: 0, width: 40, height: 30)])
        #expect(covered.top == 0)

        let camera = ReservedRegionPadding.insets(size, insets(0, 10), [CGRect(x: 0, y: 150, width: 16, height: 30)])
        #expect(camera.leading == 6)
        #expect(camera.top == 0)

        let chin = ReservedRegionPadding.insets(size, insets(0, 0, 10), [CGRect(x: 80, y: 320, width: 40, height: 70)])
        #expect(chin.bottom == 70)

        let corner = ReservedRegionPadding.insets(size, insets(), [CGRect(x: 0, y: 0, width: 30, height: 40)])
        #expect(corner.top == 40)
        #expect(corner.leading == 0)

        let hinge = CGRect(x: 186, y: 0, width: 28, height: 800)
        let wide = CGSize(width: 400, height: 800)
        let middle = ReservedRegionPadding.insets(wide, insets(), [hinge])
        #expect(middle.top == 0 && middle.bottom == 0 && middle.leading == 0 && middle.trailing == 0)

        let empty = ReservedRegionPadding.insets(.zero, insets(), [CGRect(x: 0, y: 0, width: 10, height: 10)])
        #expect(empty.top == 0)
    }

    @Test func foldDirectionAndForcedHinge() {
        #expect(Fold.kind(for: CGRect(x: 0, y: 0, width: 28, height: 800)) == .book)
        #expect(Fold.kind(for: CGRect(x: 0, y: 0, width: 800, height: 28)) == .laptop)
        #expect(Fold.kind(for: CGRect(x: 0, y: 0, width: 40, height: 40)) == .book)

        let book = DuoLaunch.syntheticHinge(.book, in: CGSize(width: 800, height: 1000))
        #expect(book.height > book.width)
        #expect(book.midX == 400)

        let laptop = DuoLaunch.syntheticHinge(.laptop, in: CGSize(width: 800, height: 1000))
        #expect(laptop.width > laptop.height)
        #expect(laptop.midY == 500)

        let forced = ChromeReading.assemble(
            size: CGSize(width: 800, height: 1000),
            safe: insets(20, 20, 20, 20),
            detectedFold: nil,
            detectedHinge: nil,
            regionFrames: [],
            forced: .book
        )
        #expect(forced.fold == .book)
        #expect(forced.hinge?.height ?? 0 > forced.hinge?.width ?? 0)

        let detected = ChromeReading.assemble(
            size: CGSize(width: 800, height: 1000),
            safe: insets(),
            detectedFold: .laptop,
            detectedHinge: laptop,
            regionFrames: [],
            forced: .book
        )
        #expect(detected.fold == .laptop)
        #expect(detected.hinge == laptop)
    }

    @Test func wideLayoutRule() {
        #expect(!PlayfieldLayout.isWide(width: 599, fold: nil, forceSplit: false))
        #expect(PlayfieldLayout.isWide(width: 600, fold: nil, forceSplit: false))
        #expect(PlayfieldLayout.isWide(width: 320, fold: .book, forceSplit: false))
        #expect(PlayfieldLayout.isWide(width: 320, fold: nil, forceSplit: true))
    }

    @Test func panesAndHudStayOffTheHinge() {
        let size = CGSize(width: 800, height: 1000)
        let safe = insets(20, 20, 20, 20)
        let bookHinge = CGRect(x: 386, y: 0, width: 28, height: 1000)
        let bookPanes = PlayfieldLayout.panes(size: size, safe: safe, reserved: insets(), fold: .book, hinge: bookHinge)
        #expect(bookPanes.count == 2)
        #expect(!bookPanes[0].intersects(bookHinge))
        #expect(!bookPanes[1].intersects(bookHinge))
        #expect(bookPanes[0].maxX <= bookHinge.minX)
        #expect(bookPanes[1].minX >= bookHinge.maxX)

        let bookHUD = PlayfieldLayout.hudFrames(size: size, safe: safe, reserved: insets(), fold: .book, hinge: bookHinge)
        #expect(bookHUD.score.maxX <= bookHinge.minX)
        #expect(bookHUD.level.minX >= bookHinge.maxX)
        #expect(bookHUD.score.minY >= safe.top)

        let laptopHinge = CGRect(x: 0, y: 486, width: 800, height: 28)
        let laptopHUD = PlayfieldLayout.hudFrames(size: size, safe: safe, reserved: insets(), fold: .laptop, hinge: laptopHinge)
        #expect(laptopHUD.score.maxY <= laptopHinge.minY)
        #expect(laptopHUD.level.maxY <= laptopHinge.minY)
        #expect(laptopHUD.score.minX < laptopHUD.level.minX)

        let announcement = PlayfieldLayout.announcementCenter(size: size, safe: safe, reserved: insets(), fold: .book, hinge: bookHinge)
        #expect(announcement.x < bookHinge.minX)
        #expect(bookPanes[0].contains(announcement))
    }

    @Test func controlsMatchTheFold() {
        let phone = CGSize(width: 390, height: 844)
        let safe = insets(59, 0, 34, 0)
        let standard = PlayfieldLayout.controls(size: phone, safe: safe, reserved: insets(), fold: nil, hinge: nil)
        #expect(standard.joystickCenter == CGPoint(x: 100, y: 690))
        #expect(standard.shootCenter == CGPoint(x: 250, y: 600))
        #expect(standard.joystickRect.minX >= safe.leading)
        #expect(standard.joystickRect.maxY <= phone.height - safe.bottom)
        #expect(standard.shootRect.maxX <= phone.width - safe.trailing)
        #expect(standard.joystickCenter.x < standard.shootCenter.x)

        let size = CGSize(width: 800, height: 1000)
        let margin = insets(20, 20, 20, 20)
        let bookHinge = CGRect(x: 386, y: 0, width: 28, height: 1000)
        let book = PlayfieldLayout.controls(size: size, safe: margin, reserved: insets(), fold: .book, hinge: bookHinge)
        #expect(book.joystickRect.maxX <= bookHinge.minX)
        #expect(book.shootRect.minX >= bookHinge.maxX)
        #expect(!book.joystickRect.intersects(bookHinge))
        #expect(!book.shootRect.intersects(bookHinge))

        let laptopHinge = CGRect(x: 0, y: 486, width: 800, height: 28)
        let laptop = PlayfieldLayout.controls(size: size, safe: margin, reserved: insets(), fold: .laptop, hinge: laptopHinge)
        #expect(laptop.joystickRect.minY >= laptopHinge.maxY)
        #expect(laptop.shootRect.minY >= laptopHinge.maxY)
        #expect(!laptop.joystickRect.intersects(laptopHinge))
        #expect(!laptop.shootRect.intersects(laptopHinge))
        #expect(laptop.joystickCenter.x < laptop.shootCenter.x)
    }
}
