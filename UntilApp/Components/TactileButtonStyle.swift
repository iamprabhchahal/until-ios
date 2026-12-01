import SwiftUI

public struct TactileButtonStyle: ButtonStyle {
    private let scaleTo: CGFloat
    private let haptic: TactileHapticStyle

    public init(scaleTo: CGFloat = 0.97, haptic: TactileHapticStyle = .soft) {
        self.scaleTo = scaleTo
        self.haptic = haptic
    }

    public func makeBody(configuration: Configuration) -> some View {
        TactileBody(configuration: configuration, scaleTo: scaleTo, haptic: haptic)
    }

    private struct TactileBody: View {
        let configuration: Configuration
        let scaleTo: CGFloat
        let haptic: TactileHapticStyle

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? scaleTo : 1.0)
                .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { _, isPressed in
                    if isPressed {
                        HapticEngine.shared.play(haptic)
                    }
                }
        }
    }
}
