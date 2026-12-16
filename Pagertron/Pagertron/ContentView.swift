//
//  ContentView.swift
//  Pagertron
//
//  Created by Tom Wentworth on 7/1/25.
//

import SwiftUI

enum CRT {
    static let background = Color(red: 0.05, green: 0.04, blue: 0.045)
    static let card = Color(red: 0.12, green: 0.09, blue: 0.09)
    static let text = Color.white
    static let muted = Color.white.opacity(0.72)
    static let orange = Color(red: 0.949, green: 0.333, blue: 0.2)
    static let field = Color(red: 0.02, green: 0.02, blue: 0.03)
}

struct ContentView: View {
    @StateObject private var gameVM = GameViewModel()
    @State private var chrome = ChromeReading()

    var body: some View {
        ZStack {
            CRT.background.ignoresSafeArea()

            switch gameVM.gameState {
            case .menu:
                MenuView(gameVM: gameVM, chrome: chrome)
            case .playing, .transitioning, .interstitial:
                GameView(gameVM: gameVM)
            case .gameOver:
                GameOverView(gameVM: gameVM, chrome: chrome)
            case .finale:
                FinaleView(gameVM: gameVM, chrome: chrome)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .readingReservedRegions()
        .onGeometryChange(for: ChromeReading.self) { proxy in
            ChromeReading.measure(proxy)
        } action: { reading in
            chrome = reading
            // The canvas reports its own size once play starts, so drawing and positions stay in one space.
            switch gameVM.gameState {
            case .menu, .gameOver, .finale:
                gameVM.resizePlayfield(to: reading.size)
            case .playing, .transitioning, .interstitial:
                break
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct MenuView: View {
    @ObservedObject var gameVM: GameViewModel
    var chrome: ChromeReading
    @ObservedObject private var audio = AudioManager.shared
    @State private var pulseScale: CGFloat = 1.0
    @State private var titlePulse: CGFloat = 1.0
    @State private var scanlineOffset: CGFloat = -100
    @State private var showStatus = false

    private var window: CGSize {
        chrome.size.width > 1 ? chrome.size : CGSize(width: 390, height: 844)
    }

    private var titleSize: CGFloat {
        min(window.width * 0.15, 120, window.height * 0.12)
    }

    var body: some View {
        ZStack {
            crtEffects
            if chrome.fold != nil, chrome.size.width > 1 {
                DuoColumns(chrome: chrome) {
                    titleBlock
                } secondary: {
                    buttons
                }
            } else {
                ScrollView {
                    VStack(spacing: 28) {
                        Spacer(minLength: 0)
                        titleBlock
                        Spacer(minLength: 0)
                        buttons
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: max(chrome.size.height, 1))
                    .padding(.top, chrome.safe.top + chrome.reserved.top)
                    .padding(.bottom, chrome.safe.bottom + chrome.reserved.bottom)
                    .padding(.horizontal, 16)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                titlePulse = 1.08
            }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulseScale = 1.05
            }
        }
        .onChange(of: window.height, initial: true) { _, height in
            scanlineOffset = -100
            withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                scanlineOffset = height + 100
            }
        }
        .sheet(isPresented: $showStatus) {
            StatusPageView()
        }
    }

    private var titleBlock: some View {
        VStack(spacing: 30) {
            Text("📟")
                .font(.system(size: 52))
                .accessibilityHidden(true)

            VStack(spacing: -10) {
                Text("PagerTron")
                    .font(.system(size: titleSize, weight: .regular, design: .serif))
                    .foregroundColor(CRT.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .frame(maxWidth: window.width * 0.8)
                    .scaleEffect(titlePulse)

                Text("by incident.io")
                    .font(.system(size: min(window.width * 0.065, 55, window.height * 0.05), weight: .medium, design: .serif))
                    .foregroundColor(CRT.orange)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: window.width * 0.8)
            }

            if gameVM.konamiActive {
                Text("Konami armed")
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .foregroundColor(CRT.orange)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    guard let input = GameRules.konamiInput(dx: value.translation.width, dy: value.translation.height) else { return }
                    gameVM.handleKonamiInput(input)
                }
        )
        .accessibilityHint("Swipe up, up, down, down, left, right, left, right on the title.")
    }

    private var buttons: some View {
        VStack(spacing: 20) {
            Button("Press to start") {
                gameVM.startGame()
            }
            .font(.system(size: min(window.width / 25, 32, max(window.height * 0.045, 16)), weight: .bold, design: .serif))
            .foregroundColor(.white)
            .padding(.horizontal, 40)
            .padding(.vertical, 18)
            .background(CRT.orange.opacity(0.88), in: RoundedRectangle(cornerRadius: 25))
            .crtGlass(cornerRadius: 25)
            .scaleEffect(pulseScale)

            BlinkingText(text: "Insert coin")
                .font(.system(size: min(18, max(window.height * 0.035, 14)), weight: .medium, design: .serif))
                .foregroundColor(CRT.orange)

            Button("Declare incident") {
                showStatus = true
            }
            .font(.system(size: min(18, max(window.height * 0.03, 14)), weight: .bold, design: .serif))
            .foregroundColor(CRT.orange)
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(CRT.orange, lineWidth: 1.5))

            Button(audio.isMuted ? "Unmute" : "Mute") {
                audio.isMuted.toggle()
            }
            .font(.system(size: 16, weight: .medium, design: .serif))
            .foregroundColor(CRT.muted)
        }
    }

    private var crtEffects: some View {
        ZStack {
            RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: Color.clear, location: 0.0),
                    .init(color: Color.clear, location: 0.6),
                    .init(color: Color.black.opacity(0.4), location: 0.8),
                    .init(color: Color.black.opacity(0.8), location: 1.0)
                ]),
                center: .center,
                startRadius: 50,
                endRadius: max(window.width, window.height) * 0.7
            )
            .allowsHitTesting(false)

            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: Color.clear, location: 0.0),
                            .init(color: Color.black.opacity(0.4), location: 0.49),
                            .init(color: Color.clear, location: 0.5),
                            .init(color: Color.black.opacity(0.4), location: 0.51),
                            .init(color: Color.clear, location: 1.0)
                        ]),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .scaleEffect(y: 0.01)
                .opacity(0.3)
                .allowsHitTesting(false)
                .offset(y: scanlineOffset)

            Rectangle()
                .fill(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: Color.cyan.opacity(0.03), location: 0.0),
                            .init(color: Color.clear, location: 0.3),
                            .init(color: Color.clear, location: 0.7),
                            .init(color: Color(red: 1.0, green: 0.0, blue: 1.0).opacity(0.03), location: 1.0)
                        ]),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .allowsHitTesting(false)
                .opacity(0.6)
        }
    }
}

struct GameOverView: View {
    let gameVM: GameViewModel
    var chrome: ChromeReading
    @State private var pulseScale: CGFloat = 1.0
    @State private var showFinalScreen = false

    var body: some View {
        ZStack {
            CRT.background.ignoresSafeArea()

            if showFinalScreen {
                IncidentIOFinalScreen(gameVM: gameVM, chrome: chrome)
            } else {
                Text("Game over")
                    .font(.system(size: min(56, max(chrome.size.height, 1) * 0.08), weight: .bold, design: .serif))
                    .foregroundColor(CRT.orange)
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .scaleEffect(pulseScale)
                    .position(PlayfieldLayout.announcementCenter(
                        size: chrome.size == .zero ? CGSize(width: 390, height: 844) : chrome.size,
                        safe: chrome.safe,
                        reserved: chrome.reserved,
                        fold: chrome.fold,
                        hinge: chrome.hinge
                    ))
                    .onAppear {
                        withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                            pulseScale = 1.05
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            showFinalScreen = true
                        }
                    }
            }
        }
    }
}

struct IncidentIOFinalScreen: View {
    let gameVM: GameViewModel
    var chrome: ChromeReading
    @State private var pulseScale: CGFloat = 1.0

    private var window: CGSize {
        chrome.size.width > 1 ? chrome.size : CGSize(width: 390, height: 844)
    }

    var body: some View {
        DuoColumns(chrome: chrome) {
            VStack(spacing: 20) {
                Text("📟")
                    .font(.system(size: min(72, window.height * 0.1)))
                    .accessibilityHidden(true)

                Text("Move fast when you break things.")
                    .font(.system(size: min(32, window.height * 0.045), weight: .bold, design: .serif))
                    .foregroundColor(CRT.text)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)

                Text("all-in-one incident management")
                    .font(.system(size: min(20, window.height * 0.03), weight: .medium, design: .serif))
                    .foregroundColor(CRT.muted)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)

                Button("get started at incident.io") {
                    if let url = URL(string: "https://incident.io") {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: min(18, window.height * 0.028), weight: .medium, design: .serif))
                .foregroundColor(CRT.orange)
                .underline()
            }
        } secondary: {
            VStack(spacing: 20) {
                Button("Play again") {
                    gameVM.setupGame()
                    gameVM.startGame()
                }
                .font(.system(size: min(24, window.height * 0.035), weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
                .padding(.horizontal, 40)
                .padding(.vertical, 18)
                .background(CRT.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(CRT.orange, lineWidth: 2)
                )
                .clipShape(RoundedRectangle(cornerRadius: 25))
                .scaleEffect(pulseScale)

                Button("Get a demo") {
                    if let url = URL(string: "https://incident.io/demo") {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: min(24, window.height * 0.035), weight: .bold, design: .serif))
                .foregroundColor(.white)
                .padding(.horizontal, 40)
                .padding(.vertical, 18)
                .background(CRT.orange)
                .clipShape(RoundedRectangle(cornerRadius: 25))
                .scaleEffect(pulseScale)
            }
            .padding(.top, 8)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulseScale = 1.05
            }
        }
    }
}

struct FinaleView: View {
    let gameVM: GameViewModel
    var chrome: ChromeReading
    @State private var letters = ["A", "A", "A"]
    @State private var saved = false
    @State private var board: [HighScoreEntry] = []

    private var window: CGSize {
        chrome.size.width > 1 ? chrome.size : CGSize(width: 390, height: 844)
    }

    private var initials: String { letters.joined() }

    var body: some View {
        ZStack {
            CRT.background.ignoresSafeArea()
            DuoColumns(chrome: chrome) {
                VStack(spacing: 16) {
                    Text("🎆 Finale! 🎆")
                        .font(.system(size: min(48, window.height * 0.07), weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                        .minimumScaleFactor(0.5)
                        .multilineTextAlignment(.center)
                    Text("Magnificent destruction!")
                        .font(.system(size: min(24, window.height * 0.04), weight: .bold, design: .serif))
                        .foregroundColor(CRT.text)
                        .minimumScaleFactor(0.5)
                        .multilineTextAlignment(.center)
                    Text("Score \(gameVM.score)")
                        .font(.system(size: min(28, window.height * 0.045), weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                    Text(gameVM.shift.label)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(CRT.muted)
                    Text("Root cause: \(gameVM.rootCause)")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundColor(CRT.text)
                        .multilineTextAlignment(.center)
                    Text("Hit rate \(String(format: "%.1f", gameVM.hitRate))%")
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(CRT.orange)
                    if !gameVM.timeline.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("TIMELINE")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .foregroundColor(CRT.orange)
                                .tracking(1)
                            ForEach(gameVM.timeline) { event in
                                Text("\(Int(event.time))s  \(event.text)")
                                    .font(.system(size: 14, weight: .medium, design: .serif))
                                    .foregroundColor(CRT.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if HighScoreBoard.qualifies(gameVM.score, in: board), !saved {
                        initialsPicker
                    }
                }
            } secondary: {
                VStack(spacing: 16) {
                    Text("HIGH SCORES")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundColor(CRT.orange)
                        .tracking(1)
                    if board.isEmpty {
                        Text("No scores yet")
                            .font(.system(size: 16, weight: .medium, design: .serif))
                            .foregroundColor(CRT.muted)
                    } else {
                        ForEach(Array(board.enumerated()), id: \.element.id) { index, entry in
                            HStack {
                                Text("\(index + 1). \(entry.initials)")
                                    .foregroundColor(CRT.text)
                                Spacer()
                                Text("\(entry.score)")
                                    .foregroundColor(CRT.orange)
                            }
                            .font(.system(size: 16, weight: .medium, design: .serif))
                        }
                    }
                    Button("Play again") {
                        gameVM.setupGame()
                        gameVM.startGame()
                    }
                    .font(.system(size: min(24, window.height * 0.035), weight: .bold, design: .serif))
                    .foregroundColor(.white)
                    .padding(.horizontal, 36)
                    .padding(.vertical, 14)
                    .background(CRT.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                }
            }
        }
        .onAppear { board = HighScoreBoard.load() }
    }

    private var initialsPicker: some View {
        VStack(spacing: 10) {
            Text("New high score")
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundColor(CRT.text)
            HStack(spacing: 16) {
                ForEach(0..<3, id: \.self) { index in
                    VStack(spacing: 6) {
                        Button("+") { bump(index, 1) }
                        Text(letters[index])
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(CRT.orange)
                            .frame(width: 36)
                        Button("−") { bump(index, -1) }
                    }
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(CRT.text)
                }
            }
            Button("Save \(initials)") {
                let entry = HighScoreEntry(initials: initials, score: gameVM.score)
                board = HighScoreBoard.insert(entry, into: board)
                HighScoreBoard.save(board)
                saved = true
            }
            .font(.system(size: 16, weight: .bold, design: .serif))
            .foregroundColor(CRT.orange)
        }
    }

    private func bump(_ index: Int, _ delta: Int) {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let current = alphabet.firstIndex(of: Character(letters[index])) ?? 0
        letters[index] = String(alphabet[(current + delta + 26) % 26])
    }
}

struct BlinkingText: View {
    let text: String
    @State private var isVisible = true

    var body: some View {
        Text(text)
            .opacity(isVisible ? 1.0 : 0.1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever()) {
                    isVisible.toggle()
                }
            }
    }
}

#Preview {
    ContentView()
}
