//
//  PlayfieldLayout.swift
//  Pagertron
//
//  Pure layout and resize math. Views measure with onGeometryChange and call into this.
//

import SwiftUI

enum PlayfieldMath {
    /// Ignore sub-point noise so a layout pass does not rescale the whole field.
    static let rescaleThreshold: CGFloat = 1

    static func shouldRescale(from old: CGSize, to new: CGSize) -> Bool {
        guard old.width > 1, old.height > 1, new.width > 1, new.height > 1 else { return false }
        return abs(old.width - new.width) > rescaleThreshold || abs(old.height - new.height) > rescaleThreshold
    }

    static func scaled(_ point: CGPoint, from old: CGSize, to new: CGSize) -> CGPoint {
        guard old.width > 0, old.height > 0 else { return point }
        return CGPoint(x: point.x * new.width / old.width, y: point.y * new.height / old.height)
    }
}

struct ControlPlacement: Equatable {
    var joystickCenter: CGPoint
    var shootCenter: CGPoint
    var joystickDiameter: CGFloat
    var shootSize: CGSize

    var joystickRect: CGRect {
        CGRect(
            x: joystickCenter.x - joystickDiameter / 2,
            y: joystickCenter.y - joystickDiameter / 2,
            width: joystickDiameter,
            height: joystickDiameter
        )
    }

    var shootRect: CGRect {
        CGRect(
            x: shootCenter.x - shootSize.width / 2,
            y: shootCenter.y - shootSize.height / 2,
            width: shootSize.width,
            height: shootSize.height
        )
    }
}

enum PlayfieldLayout {
    static let wideWidth: CGFloat = 600
    static let hingeGap: CGFloat = 12
    static let hudPanel = CGSize(width: 132, height: 74)
    static let standardJoystick: CGFloat = 120
    static let standardShoot = CGSize(width: 200, height: 300)
    static let standardSidePad: CGFloat = 40
    static let standardBottomPad: CGFloat = 60

    static func isWide(width: CGFloat, fold: Fold?, forceSplit: Bool) -> Bool {
        width >= wideWidth || fold != nil || forceSplit
    }

    static func insetRect(_ size: CGSize, _ safe: EdgeInsets, _ reserved: EdgeInsets) -> CGRect {
        let x = safe.leading + reserved.leading
        let y = safe.top + reserved.top
        let width = size.width - x - safe.trailing - reserved.trailing
        let height = size.height - y - safe.bottom - reserved.bottom
        return CGRect(x: x, y: y, width: max(0, width), height: max(0, height))
    }

    /// One rect when flat. Two rects split by the hinge when folded.
    static func panes(
        size: CGSize,
        safe: EdgeInsets,
        reserved: EdgeInsets,
        fold: Fold?,
        hinge: CGRect?
    ) -> [CGRect] {
        let full = insetRect(size, safe, reserved)
        guard let fold, let hinge, full.width > 0, full.height > 0 else { return [full] }
        switch fold {
        case .book:
            let left = CGRect(
                x: full.minX,
                y: full.minY,
                width: max(0, hinge.minX - hingeGap - full.minX),
                height: full.height
            )
            let rightX = hinge.maxX + hingeGap
            let right = CGRect(
                x: rightX,
                y: full.minY,
                width: max(0, full.maxX - rightX),
                height: full.height
            )
            return [left, right]
        case .laptop:
            let top = CGRect(
                x: full.minX,
                y: full.minY,
                width: full.width,
                height: max(0, hinge.minY - hingeGap - full.minY)
            )
            let bottomY = hinge.maxY + hingeGap
            let bottom = CGRect(
                x: full.minX,
                y: bottomY,
                width: full.width,
                height: max(0, full.maxY - bottomY)
            )
            return [top, bottom]
        }
    }

    static func hudFrames(
        size: CGSize,
        safe: EdgeInsets,
        reserved: EdgeInsets,
        fold: Fold?,
        hinge: CGRect?,
        panel: CGSize = hudPanel
    ) -> (score: CGRect, level: CGRect) {
        let regions = panes(size: size, safe: safe, reserved: reserved, fold: fold, hinge: hinge)
        let margin: CGFloat = 8
        func place(in rect: CGRect, leading: Bool) -> CGRect {
            let width = min(panel.width, max(0, rect.width - margin * 2))
            let height = min(panel.height, max(0, rect.height - margin * 2))
            let x = leading ? rect.minX + margin : rect.maxX - margin - width
            let y = rect.minY + margin
            return CGRect(x: x, y: y, width: width, height: height)
        }
        switch fold {
        case .book where regions.count >= 2:
            return (place(in: regions[0], leading: true), place(in: regions[1], leading: false))
        case .laptop where regions.count >= 2:
            return (place(in: regions[0], leading: true), place(in: regions[0], leading: false))
        default:
            let rect = regions.first ?? .zero
            return (place(in: rect, leading: true), place(in: rect, leading: false))
        }
    }

    /// Status banner sits under the score, on the left of a book hinge and above a laptop hinge.
    static func bannerCenter(
        size: CGSize,
        safe: EdgeInsets,
        reserved: EdgeInsets,
        fold: Fold?,
        hinge: CGRect?
    ) -> CGPoint {
        let frames = hudFrames(size: size, safe: safe, reserved: reserved, fold: fold, hinge: hinge)
        let y = frames.score.maxY + 36
        switch fold {
        case .book:
            return CGPoint(x: frames.score.midX, y: y)
        case .laptop, nil:
            return CGPoint(x: (frames.score.midX + frames.level.midX) / 2, y: y)
        }
    }

    static func announcementCenter(
        size: CGSize,
        safe: EdgeInsets,
        reserved: EdgeInsets,
        fold: Fold?,
        hinge: CGRect?
    ) -> CGPoint {
        let regions = panes(size: size, safe: safe, reserved: reserved, fold: fold, hinge: hinge)
        switch fold {
        case .book, .laptop:
            let pane = regions.first ?? CGRect(origin: .zero, size: size)
            return CGPoint(x: pane.midX, y: pane.midY)
        case nil:
            return CGPoint(x: size.width / 2, y: size.height / 2)
        }
    }

    static func controls(
        size: CGSize,
        safe: EdgeInsets,
        reserved: EdgeInsets,
        fold: Fold?,
        hinge: CGRect?
    ) -> ControlPlacement {
        let regions = panes(size: size, safe: safe, reserved: reserved, fold: fold, hinge: hinge)
        switch fold {
        case .book where regions.count >= 2:
            return placement(
                joystickPane: regions[0],
                shootPane: regions[1],
                bottomPad: 36,
                sidePad: 28
            )
        case .laptop where regions.count >= 2:
            return placement(
                joystickPane: regions[1],
                shootPane: regions[1],
                bottomPad: 36,
                sidePad: 28
            )
        default:
            let rect = regions.first ?? CGRect(origin: .zero, size: size)
            return placement(
                joystickPane: rect,
                shootPane: rect,
                bottomPad: standardBottomPad,
                sidePad: standardSidePad
            )
        }
    }

    private static func placement(
        joystickPane: CGRect,
        shootPane: CGRect,
        bottomPad: CGFloat,
        sidePad: CGFloat
    ) -> ControlPlacement {
        let diameter = fittedJoystick(in: joystickPane, bottomPad: bottomPad, sidePad: sidePad)
        let shoot = fittedShoot(in: shootPane, bottomPad: bottomPad, sidePad: sidePad)
        let joystick = clamp(
            CGPoint(
                x: joystickPane.minX + sidePad + diameter / 2,
                y: joystickPane.maxY - bottomPad - diameter / 2
            ),
            size: CGSize(width: diameter, height: diameter),
            in: joystickPane
        )
        let shootCenter = clamp(
            CGPoint(
                x: shootPane.maxX - sidePad - shoot.width / 2,
                y: shootPane.maxY - bottomPad - shoot.height / 2
            ),
            size: shoot,
            in: shootPane
        )
        return ControlPlacement(
            joystickCenter: joystick,
            shootCenter: shootCenter,
            joystickDiameter: diameter,
            shootSize: shoot
        )
    }

    private static func fittedJoystick(in rect: CGRect, bottomPad: CGFloat, sidePad: CGFloat) -> CGFloat {
        let room = max(0, min(rect.width - 8, rect.height - 8))
        let preferred = min(standardJoystick, max(0, min(rect.width - sidePad * 2, rect.height - bottomPad - 8)))
        if preferred >= 72 { return preferred }
        return min(standardJoystick, room)
    }

    private static func fittedShoot(in rect: CGRect, bottomPad: CGFloat, sidePad: CGFloat) -> CGSize {
        let preferredWidth = min(standardShoot.width, max(0, rect.width - sidePad * 2))
        let preferredHeight = min(standardShoot.height, max(0, rect.height - bottomPad - 8))
        return CGSize(
            width: preferredWidth >= 88 ? preferredWidth : max(0, rect.width - 8),
            height: preferredHeight >= 120 ? preferredHeight : max(0, rect.height - 8)
        )
    }

    private static func clamp(_ center: CGPoint, size: CGSize, in rect: CGRect) -> CGPoint {
        guard rect.width > 0, rect.height > 0 else { return center }
        let x: CGFloat
        if rect.width <= size.width {
            x = rect.midX
        } else {
            x = min(max(center.x, rect.minX + size.width / 2), rect.maxX - size.width / 2)
        }
        let y: CGFloat
        if rect.height <= size.height {
            y = rect.midY
        } else {
            y = min(max(center.y, rect.minY + size.height / 2), rect.maxY - size.height / 2)
        }
        return CGPoint(x: x, y: y)
    }
}

/// Menu, award, and finale content. Flat windows scroll as one column.
/// A book fold puts the two halves on either side of the hinge. A laptop fold
/// puts them above and below it.
struct DuoColumns<Primary: View, Secondary: View>: View {
    var chrome: ChromeReading
    @ViewBuilder var primary: () -> Primary
    @ViewBuilder var secondary: () -> Secondary

    var body: some View {
        fitted(
            PlayfieldLayout.panes(
                size: chrome.size,
                safe: chrome.safe,
                reserved: chrome.reserved,
                fold: chrome.fold,
                hinge: chrome.hinge
            )
        )
    }

    @ViewBuilder
    private func fitted(_ panes: [CGRect]) -> some View {
        if chrome.fold == .book, panes.count >= 2 {
            beside(panes[0], panes[1])
        } else if chrome.fold == .laptop, panes.count >= 2 {
            stackedFold(panes[0], panes[1])
        } else {
            phoneColumn
        }
    }

    private func beside(_ left: CGRect, _ right: CGRect) -> some View {
        HStack(spacing: 0) {
            scroller(left, primary())
            Color.clear.frame(width: max(0, right.minX - left.maxX), height: 1)
            scroller(right, secondary())
        }
        .padding(.leading, left.minX)
        .padding(.top, left.minY)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func stackedFold(_ top: CGRect, _ bottom: CGRect) -> some View {
        VStack(spacing: 0) {
            scroller(top, primary())
            Color.clear.frame(width: 1, height: max(0, bottom.minY - top.maxY))
            scroller(bottom, secondary())
        }
        .padding(.leading, top.minX)
        .padding(.top, top.minY)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var phoneColumn: some View {
        ScrollView {
            VStack(spacing: 24) {
                primary()
                secondary()
            }
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .frame(minHeight: max(chrome.size.height, 1))
            .padding(.top, chrome.safe.top + chrome.reserved.top + 12)
            .padding(.bottom, chrome.safe.bottom + chrome.reserved.bottom + 12)
            .padding(.horizontal, 16)
        }
    }

    private func scroller<V: View>(_ pane: CGRect, _ content: V) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                content
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: max(pane.height - 24, 0))
            .padding(12)
        }
        .frame(width: max(pane.width, 0), height: max(pane.height, 0))
    }
}
