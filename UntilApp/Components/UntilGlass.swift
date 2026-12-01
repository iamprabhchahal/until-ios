import SwiftUI

public struct UntilGlassContainer<Content: View>: View {
    private let spacing: CGFloat
    private let content: () -> Content

    public init(spacing: CGFloat = 12, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

private struct UntilGlassModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    let shape: S
    let tint: Color?
    let themeMode: ThemeMode

    func body(content: Content) -> some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: themeMode)
        if reduceTransparency {
            content
                .background(palette.surface, in: shape)
                .overlay(shape.strokeBorder(palette.borderStrong, lineWidth: 1))
        } else if #available(iOS 26.0, *) {
            let styled: Glass = tint.map { Glass.regular.tint($0) } ?? .regular
            content.glassEffect(styled, in: shape)
        } else {
            content
                .background {
                    shape.fill(.ultraThinMaterial)
                    if let tint {
                        shape.fill(tint.opacity(0.16))
                    }
                }
                .overlay(shape.strokeBorder(palette.borderStrong, lineWidth: 0.5))
        }
    }
}

public extension View {
    func untilGlass<S: InsettableShape>(
        in shape: S = Capsule(),
        interactive: Bool = false,
        tint: Color? = nil,
        themeMode: ThemeMode = .system
    ) -> some View {
        let _ = interactive // Kept for source compatibility; touch handling stays cleanly in ButtonStyle
        return modifier(
            UntilGlassModifier(
                shape: shape,
                tint: tint,
                themeMode: themeMode
            )
        )
    }
}
