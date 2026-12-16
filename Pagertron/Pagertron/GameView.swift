//
//  GameView.swift
//  Pagertron
//
//  Created by Tom Wentworth on 7/1/25.
//

import SwiftUI

struct GameView: View {
    @ObservedObject var gameVM: GameViewModel
    @State private var joystickOffset: CGSize = .zero
    @State private var joystickActive = false
    @State private var joystickCenter: CGPoint = CGPoint(x: 100, y: 600)
    @State private var isTouchingShooting = false
    @State private var chrome = ChromeReading()

    var body: some View {
        ZStack {
            Canvas { context, size in
                drawGame(context: context, size: size)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .onGeometryChange(for: ChromeReading.self) { proxy in
                ChromeReading.measure(proxy)
            } action: { reading in
                chrome = reading
                gameVM.resizePlayfield(to: reading.size)
            }

            if gameVM.gameState == .interstitial {
                OnCallEngineerAwardView(gameVM: gameVM, chrome: chrome)
            }

            if chrome.size.width > 1 {
                HUDView(gameVM: gameVM, chrome: chrome)
                    .allowsHitTesting(false)

                if gameVM.gameState == .transitioning {
                    Text("Level \(gameVM.level)")
                        .font(.system(size: min(72, chrome.size.width * 0.12), weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                        .minimumScaleFactor(0.4)
                        .lineLimit(1)
                        .position(PlayfieldLayout.announcementCenter(
                            size: chrome.size,
                            safe: chrome.safe,
                            reserved: chrome.reserved,
                            fold: chrome.fold,
                            hinge: chrome.hinge
                        ))
                        .allowsHitTesting(false)
                }

                if gameVM.gameState == .playing {
                    let frames = PlayfieldLayout.hudFrames(
                        size: chrome.size,
                        safe: chrome.safe,
                        reserved: chrome.reserved,
                        fold: chrome.fold,
                        hinge: chrome.hinge
                    )
                    if let banner = gameVM.banner {
                        Text(banner)
                            .font(.system(size: 16, weight: .bold, design: .serif))
                            .foregroundColor(CRT.orange)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(maxWidth: 240)
                            .crtGlass()
                            .position(PlayfieldLayout.bannerCenter(
                                size: chrome.size,
                                safe: chrome.safe,
                                reserved: chrome.reserved,
                                fold: chrome.fold,
                                hinge: chrome.hinge
                            ))
                            .allowsHitTesting(false)
                    }
                    Button(gameVM.isPaused ? "Resume" : "Pause") {
                        gameVM.setPaused(!gameVM.isPaused)
                    }
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .foregroundColor(CRT.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .crtGlass(cornerRadius: 14)
                    .position(x: frames.score.midX, y: frames.score.maxY + 78)

                    ModernControlsView(
                        gameVM: gameVM,
                        joystickOffset: $joystickOffset,
                        joystickActive: $joystickActive,
                        joystickCenter: $joystickCenter,
                        isTouchingShooting: $isTouchingShooting,
                        placement: PlayfieldLayout.controls(
                            size: chrome.size,
                            safe: chrome.safe,
                            reserved: chrome.reserved,
                            fold: chrome.fold,
                            hinge: chrome.hinge
                        )
                    )
                }

                if gameVM.isPaused {
                    PauseCover(gameVM: gameVM, chrome: chrome)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    private func drawGame(context: GraphicsContext, size: CGSize) {
        drawStars(context: context, size: size)

        for pager in gameVM.pagers {
            drawPager(context: context, pager: pager)
        }

        for pickup in gameVM.pickups {
            let mark = pickup.kind == .rollback ? "⏪" : "🚩"
            context.draw(Text(mark).font(.system(size: 28)), at: pickup.position)
        }

        if let bug = gameVM.bug {
            drawBug(context: context, bug: bug)
        }

        for missile in gameVM.missiles {
            drawMissile(context: context, missile: missile)
        }

        drawPlayer(context: context, player: gameVM.player)

        for explosion in gameVM.explosions {
            drawExplosion(context: context, explosion: explosion)
        }

        for floatingScore in gameVM.floatingScores {
            drawFloatingScore(context: context, floatingScore: floatingScore)
        }

        if gameVM.shift == .night {
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black.opacity(0.42)))
        }
    }

    private func drawStars(context: GraphicsContext, size: CGSize) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(CRT.field)
        )

        for i in 0..<100 {
            let x = CGFloat((i * 37) % Int(max(size.width, 1)))
            let y = CGFloat((i * 73) % Int(max(size.height, 1)))
            let brightness = CGFloat(0.1 + (Double(i) * 0.007).truncatingRemainder(dividingBy: 0.4))

            context.fill(
                Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)),
                with: .color(.white.opacity(brightness))
            )
        }
    }

    private func drawPlayer(context: GraphicsContext, player: Player) {
        var context = context

        context.translateBy(x: player.position.x, y: player.position.y)
        context.rotate(by: Angle(degrees: player.rotation))
        context.translateBy(x: -player.position.x, y: -player.position.y)

        let opacity: Double = {
            if player.isInvulnerable {
                let flashTime = player.invulnerableTime.truncatingRemainder(dividingBy: 0.2)
                return flashTime < 0.1 ? 0.3 : 1.0
            } else {
                return 1.0
            }
        }()

        if opacity > 0.5 {
            let playerText = Text("🔥")
                .font(.system(size: GameConstants.playerSize))

            context.draw(playerText, at: player.position)
        }

        if player.isThrusting {
            let thrusterRect = CGRect(
                x: player.position.x - 10,
                y: player.position.y + GameConstants.playerSize / 2,
                width: 20,
                height: 15
            )

            context.fill(
                Path(ellipseIn: thrusterRect),
                with: .color(.orange.opacity(0.7 * opacity))
            )
        }
    }

    private func drawPager(context: GraphicsContext, pager: Pager) {
        if pager.isExploding {
            let explosionSize = GameConstants.pagerSize * (1 + CGFloat(pager.explosionTime * 4))
            let explosionRect = CGRect(
                x: pager.position.x - explosionSize / 2,
                y: pager.position.y - explosionSize / 2,
                width: explosionSize,
                height: explosionSize
            )

            context.fill(
                Path(ellipseIn: explosionRect),
                with: .color(.red.opacity(1.0 - pager.explosionTime * 2))
            )
        } else {
            let distance = hypot(pager.position.x - gameVM.player.position.x, pager.position.y - gameVM.player.position.y)
            let opacity = pager.kind == .silent ? EnemyRules.silentOpacity(distance: distance) : 1
            let size = pager.kind == .boss ? GameConstants.pagerSize * 2.4 : (pager.kind == .mini ? 18 : GameConstants.pagerSize)
            let mark = pager.kind == .boss ? "📟" : "📟"
            var faded = context
            faded.opacity = opacity
            faded.draw(Text(mark).font(.system(size: size)), at: pager.position)
            if pager.kind == .vibrating, pager.dashRemaining > 0 {
                faded.draw(Text("📳").font(.system(size: 14)), at: CGPoint(x: pager.position.x + 16, y: pager.position.y - 16))
            }
        }
    }

    private func drawMissile(context: GraphicsContext, missile: Missile) {
        let missileSize = missile.isKonami ? GameConstants.konamiMissileSize : GameConstants.missileSize
        let missileRect = CGRect(
            x: missile.position.x - missileSize / 2,
            y: missile.position.y - missileSize / 2,
            width: missileSize,
            height: missileSize
        )

        let color: Color = missile.isKonami ? .purple : .yellow

        context.fill(
            Path(ellipseIn: missileRect),
            with: .color(color)
        )
    }

    private func drawExplosion(context: GraphicsContext, explosion: Explosion) {
        let explosionRect = CGRect(
            x: explosion.position.x - 25 * explosion.scale,
            y: explosion.position.y - 25 * explosion.scale,
            width: 50 * explosion.scale,
            height: 50 * explosion.scale
        )

        context.fill(
            Path(ellipseIn: explosionRect),
            with: .color(.orange.opacity(explosion.opacity))
        )
    }

    private func drawBug(context: GraphicsContext, bug: Bug) {
        let bugText = Text("🐛")
            .font(.system(size: GameConstants.bugSize))

        context.draw(bugText, at: bug.position)
    }

    private func drawFloatingScore(context: GraphicsContext, floatingScore: FloatingScore) {
        let fontSize: CGFloat = floatingScore.isBugScore ? 16 : 20
        let color = floatingScore.isBugScore ? Color.green : CRT.orange

        let scoreText = Text(floatingScore.text)
            .font(.system(size: fontSize, weight: .bold, design: .serif))
            .foregroundColor(color.opacity(floatingScore.opacity))

        context.draw(scoreText, at: floatingScore.position)
    }
}

struct HUDView: View {
    @ObservedObject var gameVM: GameViewModel
    var chrome: ChromeReading

    var body: some View {
        let frames = PlayfieldLayout.hudFrames(
            size: chrome.size,
            safe: chrome.safe,
            reserved: chrome.reserved,
            fold: chrome.fold,
            hinge: chrome.hinge
        )
        ZStack(alignment: .topLeading) {
            Color.clear
            VStack(alignment: .leading, spacing: 6) {
                panel(title: "Score", value: "\(gameVM.score)")
                Text(String(repeating: "🔥", count: max(gameVM.lives, 0)))
                    .font(.system(size: 16))
                    .accessibilityLabel("\(gameVM.lives) lives")
                if gameVM.weaponUpgraded {
                    Text("2x \(max(0, Int(ceil(gameVM.weaponUpgradeRemaining))))s")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                }
                Text(gameVM.shift.label)
                    .font(.system(size: 12, weight: .bold, design: .serif))
                    .foregroundColor(CRT.orange)
                ForEach(Array(gameVM.flags.keys), id: \.self) { flag in
                    FlagChip(name: flag.title, on: true)
                }
            }
            .frame(maxWidth: max(frames.score.width, 0), alignment: .leading)
            .offset(x: frames.score.minX, y: frames.score.minY)
            VStack(alignment: .trailing, spacing: 8) {
                panel(title: "Level", value: "\(gameVM.level)")
                if gameVM.konamiActive {
                    panel(title: "Konami", value: "Active!")
                }
            }
            .frame(maxWidth: max(frames.level.width, 0), alignment: .trailing)
            .offset(x: frames.level.minX, y: frames.level.minY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func panel(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: title == "Konami" ? 12 : 14, weight: .bold, design: .serif))
                .foregroundColor(CRT.orange)
                .tracking(1)

            Text(value)
                .font(.system(size: title == "Konami" ? 16 : 24, weight: .bold, design: .serif))
                .foregroundColor(CRT.orange)
                .tracking(title == "Konami" ? 1 : 2)
        }
        .padding(.horizontal, title == "Konami" ? 12 : 16)
        .padding(.vertical, title == "Konami" ? 8 : 10)
        .crtGlass()
    }
}

private struct PauseCover: View {
    @ObservedObject var gameVM: GameViewModel
    var chrome: ChromeReading
    @State private var showStatus = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            DuoColumns(chrome: chrome) {
                VStack(spacing: 12) {
                    Text("Paused")
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                    Text(gameVM.shift.label)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(CRT.text)
                    Button("Resume") { gameVM.setPaused(false) }
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .background(CRT.orange.opacity(0.85), in: Capsule())
                        .crtGlass(cornerRadius: 22)
                }
            } secondary: {
                Button("Declare incident") { showStatus = true }
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(CRT.orange)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .crtGlass(cornerRadius: 18)
            }
        }
        .sheet(isPresented: $showStatus) { StatusPageView() }
    }
}

private struct FlagChip: View {
    var name: String
    var on: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text(name)
                .font(.system(size: 11, weight: .bold, design: .serif))
                .foregroundColor(CRT.orange)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Capsule()
                .fill(on ? CRT.orange : Color.gray.opacity(0.45))
                .frame(width: 36, height: 20)
                .overlay(alignment: on ? .trailing : .leading) {
                    Circle().fill(Color.white).padding(2)
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: on)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .crtGlass(cornerRadius: 12)
    }
}

struct ModernControlsView: View {
    @ObservedObject var gameVM: GameViewModel
    @Binding var joystickOffset: CGSize
    @Binding var joystickActive: Bool
    @Binding var joystickCenter: CGPoint
    @Binding var isTouchingShooting: Bool
    var placement: ControlPlacement

    var body: some View {
        ZStack {
            VirtualJoystick(
                gameVM: gameVM,
                offset: $joystickOffset,
                isActive: $joystickActive,
                center: $joystickCenter
            )
            .frame(width: 120, height: 120)
            .scaleEffect(placement.joystickDiameter / 120)
            .position(placement.joystickCenter)

            shootZone
                .frame(width: placement.shootSize.width, height: placement.shootSize.height)
                .position(placement.shootCenter)

            Text("Move")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundColor(CRT.orange.opacity(0.7))
                .position(
                    x: placement.joystickCenter.x,
                    y: placement.joystickCenter.y - placement.joystickDiameter / 2 - 16
                )
                .allowsHitTesting(false)

            Text("Shoot")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundColor(CRT.orange.opacity(0.7))
                .position(
                    x: placement.shootCenter.x,
                    y: placement.shootCenter.y - placement.shootSize.height / 2 - 16
                )
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var shootZone: some View {
        Rectangle()
            .fill(Color.clear)
            .overlay(
                Circle()
                    .stroke(CRT.orange.opacity(0.6), lineWidth: 3)
                    .fill(CRT.orange.opacity(0.1))
                    .frame(width: min(120, placement.shootSize.width), height: min(120, placement.shootSize.width))
                    .scaleEffect(isTouchingShooting ? 1.2 : 0.8)
                    .animation(.easeInOut(duration: 0.1), value: isTouchingShooting)
                    .opacity(isTouchingShooting ? 1 : 0.3)
            )
            .contentShape(Rectangle())
            .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity) {
            } onPressingChanged: { pressing in
                isTouchingShooting = pressing
                gameVM.setShooting(pressing)
            }
    }
}

struct VirtualJoystick: View {
    @ObservedObject var gameVM: GameViewModel
    @Binding var offset: CGSize
    @Binding var isActive: Bool
    @Binding var center: CGPoint

    private let maxDistance: CGFloat = 50

    var body: some View {
        ZStack {
            Circle()
                .stroke(CRT.orange.opacity(0.6), lineWidth: 3)
                .fill(CRT.orange.opacity(0.1))
                .frame(width: 100, height: 100)

            Circle()
                .fill(CRT.orange.opacity(0.8))
                .frame(width: 40, height: 40)
                .offset(offset)
                .scaleEffect(isActive ? 1.2 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: isActive)
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    isActive = true

                    let distance = sqrt(pow(value.translation.width, 2) + pow(value.translation.height, 2))

                    if distance <= maxDistance {
                        offset = value.translation
                    } else {
                        let angle = atan2(value.translation.height, value.translation.width)
                        offset = CGSize(
                            width: cos(angle) * maxDistance,
                            height: sin(angle) * maxDistance
                        )
                    }

                    let normalizedX = offset.width / maxDistance
                    let normalizedY = offset.height / maxDistance

                    let thrustMagnitude = sqrt(pow(normalizedX, 2) + pow(normalizedY, 2))
                    gameVM.setThrusting(thrustMagnitude > 0.1)

                    if thrustMagnitude > 0.1 {
                        var angle = atan2(normalizedY, normalizedX) * 180 / .pi

                        if gameVM.invertControls {
                            angle += 180
                        }

                        gameVM.setPlayerRotation(angle - 90)
                    }
                }
                .onEnded { _ in
                    isActive = false
                    withAnimation(.easeOut(duration: 0.2)) {
                        offset = .zero
                    }
                    gameVM.setThrusting(false)
                }
        )
    }
}

struct OnCallEngineerAwardView: View {
    @ObservedObject var gameVM: GameViewModel
    var chrome: ChromeReading
    @State private var certificateScale: CGFloat = 0.5
    @State private var titlePulse: CGFloat = 1.0
    @State private var fireGlow: Bool = false
    @State private var showStats: Bool = false
    @State private var confettiOffset: CGFloat = -50

    private var windowHeight: CGFloat {
        chrome.size.height > 1 ? chrome.size.height : 844
    }

    private var scale: CGFloat {
        if windowHeight < 500 { return 0.72 }
        if windowHeight < 700 { return 0.86 }
        return 1
    }

    var body: some View {
        ZStack {
            CRT.background.ignoresSafeArea()

            ForEach(0..<8, id: \.self) { index in
                Text(["🎉", "🏆", "⭐", "🎊"][index % 4])
                    .font(.system(size: 30 * scale))
                    .offset(
                        x: CGFloat(index * 40 - 140),
                        y: confettiOffset + CGFloat(index * 20)
                    )
                    .opacity(0.6)
                    .allowsHitTesting(false)
                    .animation(
                        .linear(duration: 8.0).repeatForever(autoreverses: false),
                        value: confettiOffset
                    )
            }

            DuoColumns(chrome: chrome) {
                awardHeader
            } secondary: {
                awardStats
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                titlePulse = 1.1
            }
            fireGlow = true
            confettiOffset = windowHeight + 100
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6, blendDuration: 0)) {
                certificateScale = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    showStats = true
                }
            }
        }
        .onChange(of: windowHeight) { _, height in
            confettiOffset = height + 100
        }
    }

    private var awardHeader: some View {
        VStack(spacing: 12 * scale) {
            Text("🏆 CONGRATULATIONS! 🏆")
                .font(.system(size: 20 * scale, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
                .tracking(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)

            Text("PageDestroyer Technologies")
                .font(.system(size: 14 * scale, weight: .medium, design: .serif))
                .foregroundColor(CRT.muted)

            Text("ON-CALL ENGINEER")
                .font(.system(size: 22 * scale, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
                .tracking(2)
                .scaleEffect(titlePulse)
                .minimumScaleFactor(0.6)

            Text("OF THE MONTH")
                .font(.system(size: 22 * scale, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
                .tracking(2)
                .scaleEffect(titlePulse)
                .minimumScaleFactor(0.6)

            Text("🔥")
                .font(.system(size: 60 * scale))
                .shadow(color: fireGlow ? .yellow : .orange, radius: fireGlow ? 15 : 8)
                .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: fireGlow)

            Text("Excellence in")
                .font(.system(size: 14 * scale, weight: .medium, design: .serif))
                .foregroundColor(CRT.muted)

            Text("INCIDENT RESPONSE")
                .font(.system(size: 18 * scale, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
                .tracking(2)
        }
        .padding(20)
        .background(certificateBackground)
        .scaleEffect(certificateScale)
    }

    @ViewBuilder
    private var awardStats: some View {
        if showStats {
            VStack(spacing: 12) {
                Text("PERFORMANCE REPORT")
                    .font(.system(size: 18 * scale, weight: .bold, design: .serif))
                    .foregroundColor(CRT.text)
                    .tracking(2)
                    .multilineTextAlignment(.center)

                statRow("SHOTS FIRED", "\(gameVM.totalMissilesFired)")
                statRow("PAGERS KILLED", "\(gameVM.totalPagersKilled)")
                statRow("BUGS SQUASHED", "\(gameVM.totalBugsKilled)")

                VStack(spacing: 6) {
                    Text("HIT RATE")
                        .font(.system(size: 18 * scale, weight: .bold, design: .serif))
                        .foregroundColor(CRT.text)
                        .tracking(2)
                    Text("\(String(format: "%.1f", gameVM.hitRate))%")
                        .font(.system(size: 28 * scale, weight: .bold, design: .serif))
                        .foregroundColor(hitRateColor(gameVM.hitRate))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 6) {
                    Text("ESCALATION POLICY")
                        .font(.system(size: 14 * scale, weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                        .tracking(1)
                    Text("The primary. Then the secondary. Then everyone who has ever deployed on a Friday.")
                        .font(.system(size: 14 * scale, weight: .medium, design: .serif))
                        .foregroundColor(CRT.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)

                VStack(alignment: .trailing, spacing: 4) {
                    Text("_________________")
                        .font(.system(size: 12 * scale, weight: .medium, design: .serif))
                        .foregroundColor(CRT.muted)
                    Text("Chief Technology Officer")
                        .font(.system(size: 12 * scale, weight: .medium, design: .serif))
                        .foregroundColor(CRT.muted)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(20)
            .background(certificateBackground)
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16 * scale, weight: .medium, design: .serif))
                .foregroundColor(CRT.text)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 16 * scale, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
        }
    }

    private var certificateBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15)
                .fill(CRT.card.opacity(0.95))
            RoundedRectangle(cornerRadius: 15)
                .stroke(CRT.orange, lineWidth: 3)
            RoundedRectangle(cornerRadius: 12)
                .stroke(CRT.orange.opacity(0.3), lineWidth: 1)
                .padding(8)
        }
    }

    private func hitRateColor(_ rate: Double) -> Color {
        switch rate {
        case 80...:
            return .green
        case 60..<80:
            return .orange
        case 40..<60:
            return CRT.orange
        default:
            return .red
        }
    }
}
