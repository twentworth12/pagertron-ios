//
//  Duo.swift
//  Pagertron
//
//  Adapted from grokbot-apps Trips/Duo.swift. iOS 27.1 hinge and camera
//  APIs stay behind availability checks so the deployment target can remain 18.5.
//

import SwiftUI

/// Pads content off active occlusion regions (cameras, Dynamic Island) and off a
/// division region (the hinge) that touches an edge. Sizes come from onGeometryChange.
struct ReservedRegionPadding: ViewModifier {
    @State private var insets = EdgeInsets()

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content
                .padding(insets)
                .onGeometryChange(for: EdgeInsets.self) { proxy in
                    Self.insets(
                        proxy.size,
                        proxy.safeAreaInsets,
                        proxy.pagertronReservedFrames()
                    )
                } action: { insets = $0 }
                .animation(.smooth, value: insets)
        } else {
            content
        }
    }

    /// Regions that touch an outer-quarter edge band push content in from that edge,
    /// beyond the safe area. A hinge through the middle does not, because text and
    /// controls are placed in the panes on either side of it instead.
    nonisolated static func insets(_ size: CGSize, _ safe: EdgeInsets, _ frames: [CGRect]) -> EdgeInsets {
        var e = EdgeInsets()
        guard size.width > 0, size.height > 0 else { return e }
        let bounds = CGRect(origin: .zero, size: size)
        for raw in frames {
            let r = raw.intersection(bounds)
            guard !r.isNull, r.width > 0 || r.height > 0 else { continue }
            if r.minY <= size.height * 0.25, r.maxY < size.height * 0.5 {
                e.top = max(e.top, r.maxY - safe.top)
            } else if r.maxY >= size.height * 0.75, r.minY > size.height * 0.5 {
                e.bottom = max(e.bottom, size.height - r.minY - safe.bottom)
            } else if r.minX <= size.width * 0.25, r.maxX < size.width * 0.5 {
                e.leading = max(e.leading, r.maxX - safe.leading)
            } else if r.maxX >= size.width * 0.75, r.minX > size.width * 0.5 {
                e.trailing = max(e.trailing, size.width - r.minX - safe.trailing)
            }
        }
        e.top = max(0, e.top)
        e.bottom = max(0, e.bottom)
        e.leading = max(0, e.leading)
        e.trailing = max(0, e.trailing)
        return e
    }
}

extension View {
    func avoidingReservedRegions() -> some View { modifier(ReservedRegionPadding()) }
}

/// Which way the fold runs right now. Nil when the window is flat.
enum Fold: Equatable, Sendable {
    case book
    case laptop

    /// A hinge taller than it is wide is book style. Wider than tall is laptop style.
    /// A square hinge is treated as book.
    static func kind(for frame: CGRect) -> Fold {
        frame.height >= frame.width ? .book : .laptop
    }
}

extension GeometryProxy {
    nonisolated func activeFold() -> Fold? {
        guard #available(iOS 27.1, *),
              let region = reservedRegions(kind: .division).first(where: \.isActive) else { return nil }
        return Fold.kind(for: region.frame)
    }

    /// The active hinge frame in this view's coordinates, if any.
    nonisolated func activeDivisionFrame() -> CGRect? {
        guard #available(iOS 27.1, *),
              let region = reservedRegions(kind: .division).first(where: \.isActive) else { return nil }
        return region.frame
    }

    nonisolated func pagertronReservedFrames() -> [CGRect] {
        guard #available(iOS 27.1, *) else { return [] }
        return reservedRegions(kind: .occlusion).map(\.frame) + reservedRegions(kind: .division).map(\.frame)
    }
}

extension EnvironmentValues {
    /// Extra insets, beyond the safe area, that keep text off reserved regions.
    @Entry var reservedInsets = EdgeInsets()
}

struct ReservedRegionReader: ViewModifier {
    @State private var insets = EdgeInsets()

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content
                .environment(\.reservedInsets, insets)
                .onGeometryChange(for: EdgeInsets.self) { proxy in
                    ReservedRegionPadding.insets(
                        proxy.size,
                        proxy.safeAreaInsets,
                        proxy.pagertronReservedFrames()
                    )
                } action: { insets = $0 }
        } else {
            content
        }
    }
}

extension View {
    func readingReservedRegions() -> some View { modifier(ReservedRegionReader()) }
}

/// PAGERTRON_FORCE_SPLIT fakes an unfolded Duo in the simulator.
/// "1", "true", and "book" fold like a book. "laptop" folds flat.
enum DuoLaunch {
    static let forceSplitKey = "PAGERTRON_FORCE_SPLIT"
    static let hingeThickness: CGFloat = 28

    static var forcedFold: Fold? {
        switch ProcessInfo.processInfo.environment[forceSplitKey]?.lowercased() {
        case "1", "true", "book":
            return .book
        case "laptop":
            return .laptop
        default:
            return nil
        }
    }

    static var forceSplit: Bool { forcedFold != nil }

    static func syntheticHinge(_ fold: Fold, in size: CGSize) -> CGRect {
        switch fold {
        case .book:
            let width = hingeThickness
            return CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
        case .laptop:
            let height = hingeThickness
            return CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
        }
    }
}

/// One geometry sample: window size, safe area, camera padding, and the fold.
struct ChromeReading: Equatable {
    var size: CGSize = .zero
    var safeTop: CGFloat = 0
    var safeBottom: CGFloat = 0
    var safeLeading: CGFloat = 0
    var safeTrailing: CGFloat = 0
    var reservedTop: CGFloat = 0
    var reservedBottom: CGFloat = 0
    var reservedLeading: CGFloat = 0
    var reservedTrailing: CGFloat = 0
    var fold: Fold? = nil
    var hinge: CGRect? = nil

    var safe: EdgeInsets {
        EdgeInsets(top: safeTop, leading: safeLeading, bottom: safeBottom, trailing: safeTrailing)
    }

    var reserved: EdgeInsets {
        EdgeInsets(top: reservedTop, leading: reservedLeading, bottom: reservedBottom, trailing: reservedTrailing)
    }

    /// Wide window, a real fold, or a forced split. iPhone landscape is often wider
    /// than 600 pt, so controls still follow `fold` rather than this flag alone.
    var isWide: Bool {
        PlayfieldLayout.isWide(width: size.width, fold: fold, forceSplit: DuoLaunch.forceSplit)
    }

    static func assemble(
        size: CGSize,
        safe: EdgeInsets,
        detectedFold: Fold?,
        detectedHinge: CGRect?,
        regionFrames: [CGRect],
        forced: Fold?
    ) -> ChromeReading {
        let fold = detectedFold ?? forced
        let hinge: CGRect? = {
            if let detectedHinge { return detectedHinge }
            guard detectedFold == nil, let forced, size.width > 0, size.height > 0 else { return nil }
            return DuoLaunch.syntheticHinge(forced, in: size)
        }()
        let reserved = ReservedRegionPadding.insets(size, safe, regionFrames)
        return ChromeReading(
            size: size,
            safeTop: safe.top,
            safeBottom: safe.bottom,
            safeLeading: safe.leading,
            safeTrailing: safe.trailing,
            reservedTop: reserved.top,
            reservedBottom: reserved.bottom,
            reservedLeading: reserved.leading,
            reservedTrailing: reserved.trailing,
            fold: fold,
            hinge: hinge
        )
    }

    static func measure(_ proxy: GeometryProxy) -> ChromeReading {
        assemble(
            size: proxy.size,
            safe: proxy.safeAreaInsets,
            detectedFold: proxy.activeFold(),
            detectedHinge: proxy.activeDivisionFrame(),
            regionFrames: proxy.pagertronReservedFrames(),
            forced: DuoLaunch.forcedFold
        )
    }
}
