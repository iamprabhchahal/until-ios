import SwiftUI

public struct TactileButtonStyle: ButtonStyle {
    private let scaleTo: CGFloat
    private let haptic: TactileHapticStyle

    public init(scaleTo: CGFloat = 0.965, haptic: TactileHapticStyle = .soft) {
        self.scaleTo = scaleTo
        self.haptic = haptic
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? scaleTo : 1.0)
            .opacity(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    HapticEngine.shared.play(haptic)
                }
            }
    }
}
