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
        softGenerator.prepare()
        rigidGenerator.prepare()
        lightGenerator.prepare()
        selectionGenerator.prepare()
        notificationGenerator.prepare()
    }

    private func ensureCoreEngineReady() -> CHHapticEngine? {
        guard supportsCoreHaptics else { return nil }
        if let engine { return engine }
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
            return hapticEngine
        } catch {
            logger.debug("CoreHaptics unavailable, using UIKit haptics: \(error.localizedDescription, privacy: .public)")
            supportsCoreHaptics = false
            return nil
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
        softGenerator.impactOccurred(intensity: 0.85)
        softGenerator.prepare()
    }

    public func playRigidImpact() {
        guard isEnabled else { return }
        rigidGenerator.impactOccurred(intensity: 0.92)
        rigidGenerator.prepare()
    }

    public func playLightImpact() {
        guard isEnabled else { return }
        lightGenerator.impactOccurred(intensity: 0.72)
        lightGenerator.prepare()
    }

    public func playSelection() {
        guard isEnabled else { return }
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    public func playSuccess() {
        guard isEnabled else { return }
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }

    /// Two-stage Core Haptics tactile envelope matching the card-reveal spring.
    public func playRevealPulse() {
        guard isEnabled else { return }
        if let engine = ensureCoreEngineReady() {
            do {
                try engine.start()
                let events = [
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.28),
                        ],
                        relativeTime: 0.0
                    ),
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.92),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85),
                        ],
                        relativeTime: 0.085
                    ),
                ]
                let pattern = try CHHapticPattern(events: events, parameters: [])
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
                return
            } catch {
                // Fall back to synchronized UIKit two-tap below
            }
        }

        softGenerator.impactOccurred(intensity: 0.85)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(85))
            guard self.isEnabled else { return }
            self.rigidGenerator.impactOccurred(intensity: 0.95)
            self.rigidGenerator.prepare()
        }
    }
}
