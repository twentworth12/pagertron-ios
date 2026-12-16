//
//  SoundEffects.swift
//  Pagertron
//
//  Short synthesized effects. No bundled audio assets.
//

import AVFoundation
import CoreHaptics
import UIKit

enum Feel {
    static func pagerBuzz() {
        guard !AudioManager.shared.isMuted else { return }
        Haptics.shared.buzz()
        Tones.shared.play(.buzz)
    }

    static func crunch() {
        guard !AudioManager.shared.isMuted else { return }
        Haptics.shared.crunch()
        Tones.shared.play(.crunch)
    }

    static func thud() {
        guard !AudioManager.shared.isMuted else { return }
        Haptics.shared.thud()
        Tones.shared.play(.thud)
    }
}

private final class Haptics {
    static let shared = Haptics()

    private let buzzGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let crunchGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let thudGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let thudNote = UINotificationFeedbackGenerator()
    private var engine: CHHapticEngine?

    private init() {
        buzzGenerator.prepare()
        crunchGenerator.prepare()
        thudGenerator.prepare()
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        try? engine?.start()
    }

    func buzz() {
        buzzGenerator.impactOccurred(intensity: 0.7)
    }

    func crunch() {
        crunchGenerator.impactOccurred(intensity: 0.9)
    }

    func thud() {
        thudGenerator.impactOccurred(intensity: 1)
        thudNote.notificationOccurred(.error)
        guard let engine else { return }
        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [intensity, sharpness], relativeTime: 0, duration: 0.22)
        guard let pattern = try? CHHapticPattern(events: [event], parameters: []),
              let player = try? engine.makePlayer(with: pattern) else { return }
        try? engine.start()
        try? player.start(atTime: 0)
    }
}

private final class Tones {
    static let shared = Tones()

    enum Kind { case buzz, crunch, thud }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
    private var ready = false

    private init() {
        guard let format else { return }
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
    }

    func play(_ kind: Kind) {
        guard AudioManager.shared.isMuted == false, let buffer = makeBuffer(kind) else { return }
        if !ready {
            do {
                try engine.start()
                ready = true
            } catch {
                return
            }
        }
        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    private func makeBuffer(_ kind: Kind) -> AVAudioPCMBuffer? {
        guard let format else { return nil }
        let rate = format.sampleRate
        let seconds: Double
        switch kind {
        case .buzz: seconds = 0.16
        case .crunch: seconds = 0.07
        case .thud: seconds = 0.28
        }
        let frames = AVAudioFrameCount(rate * seconds)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        buffer.frameLength = frames
        guard let samples = buffer.floatChannelData?[0] else { return nil }
        for i in 0..<Int(frames) {
            let t = Double(i) / rate
            let sample: Float
            switch kind {
            case .buzz:
                let square: Float = sin(2 * .pi * 220 * t) >= 0 ? 0.35 : -0.35
                let tremolo = Float(0.55 + 0.45 * sin(2 * .pi * 28 * t))
                sample = square * tremolo
            case .crunch:
                let noise = Float.random(in: -1...1)
                let decay = Float(exp(-28 * t))
                sample = noise * 0.45 * decay
            case .thud:
                let decay = Float(exp(-10 * t))
                sample = Float(sin(2 * .pi * 70 * t)) * 0.8 * decay
            }
            samples[i] = sample
        }
        return buffer
    }
}
