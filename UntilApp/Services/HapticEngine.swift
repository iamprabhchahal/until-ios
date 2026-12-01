import CoreHaptics
import Foundation
import os
import UIKit

public enum TactileHapticStyle: Sendable {
    case soft
    case rigid
    case light
    case selection
    case none
}

@MainActor
public final class HapticEngine {
    public static let shared = HapticEngine()

    private let logger = Logger(subsystem: "com.until.countdown", category: "Haptics")
    private var engine: CHHapticEngine?
    private var supportsCoreHaptics: Bool = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    public var isEnabled: Bool = true

    private let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let rigidGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        prepareEngineIfNeeded()
    }

    private func prepareEngineIfNeeded() {
        guard supportsCoreHaptics, engine == nil else { return }
        do {
            let hapticEngine = try CHHapticEngine()
            hapticEngine.playsHapticsOnly = true
            hapticEngine.isAutoShutdownEnabled = true
            hapticEngine.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.engine?.start()
                }
            }
            hapticEngine.stoppedHandler = { [weak self] _ in
                Task { @MainActor in
                    self?.engine = nil
                }
            }
            try hapticEngine.start()
            self.engine = hapticEngine
        } catch {
            logger.debug("CoreHaptics unavailable, falling back to UIKit feedback generators: \(error.localizedDescription, privacy: .public)")
            supportsCoreHaptics = false
        }
    }

    private func playCoreTransientPattern(_ events: [(time: TimeInterval, intensity: Float, sharpness: Float)]) -> Bool {
        guard isEnabled, supportsCoreHaptics else { return false }
        prepareEngineIfNeeded()
        guard let engine else { return false }
        do {
            try engine.start()
            let chEvents = events.map { item in
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: item.intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: item.sharpness),
                    ],
                    relativeTime: item.time
                )
            }
            let pattern = try CHHapticPattern(events: chEvents, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            return false
        }
    }

    public func play(_ style: TactileHapticStyle) {
        switch style {
        case .soft:
            playSoftImpact()
        case .rigid:
            playRigidImpact()
        case .light:
            playLightImpact()
        case .selection:
            playSelection()
        case .none:
            break
        }
    }

    public func playSoftImpact() {
        guard isEnabled else { return }
        if playCoreTransientPattern([(0, 0.58, 0.24)]) { return }
        softGenerator.prepare()
        softGenerator.impactOccurred(intensity: 0.8)
    }

    public func playRigidImpact() {
        guard isEnabled else { return }
        if playCoreTransientPattern([(0, 0.88, 0.86)]) { return }
        rigidGenerator.prepare()
        rigidGenerator.impactOccurred(intensity: 0.9)
    }

    public func playLightImpact() {
        guard isEnabled else { return }
        lightGenerator.prepare()
        lightGenerator.impactOccurred(intensity: 0.7)
    }

    public func playSelection() {
        guard isEnabled else { return }
        selectionGenerator.prepare()
        selectionGenerator.selectionChanged()
    }

    public func playSuccess() {
        guard isEnabled else { return }
        notificationGenerator.prepare()
        notificationGenerator.notificationOccurred(.success)
    }

    /// Two-stage Core Haptics tactile envelope matching the card-reveal spring.
    public func playRevealPulse() {
        guard isEnabled else { return }
        if playCoreTransientPattern([
            (0.0, 0.65, 0.28),
            (0.085, 0.92, 0.85),
        ]) {
            return
        }
        softGenerator.prepare()
        softGenerator.impactOccurred(intensity: 0.85)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(85))
            guard self.isEnabled else { return }
            self.rigidGenerator.prepare()
            self.rigidGenerator.impactOccurred(intensity: 0.95)
        }
    }
}
