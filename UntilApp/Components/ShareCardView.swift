import SwiftUI

public struct ShareCardView: View {
    public let event: CountdownEvent
    public let category: EventCategory?
    public let display: CountdownDisplay
    public let activeFont: EventFontKey

    public init(
        event: CountdownEvent,
        category: EventCategory?,
        display: CountdownDisplay,
        activeFont: EventFontKey
    ) {
        self.event = event
        self.category = category
        self.display = display
        self.activeFont = activeFont
    }

    public var body: some View {
        ZStack {
            EventBackgroundView(
                backgroundType: event.backgroundType,
                backgroundValue: event.backgroundValue,
                cropScale: event.cropScale,
                cropOffsetX: event.cropOffsetX,
                cropOffsetY: event.cropOffsetY,
                dimOpacity: event.dimOpacity
            )

            VStack(spacing: 14) {
                HStack {
                    Text("UNTIL")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(2.2)
                        .foregroundStyle(Color.white.opacity(0.75))

                    Spacer()

                    if let category {
                        HStack(spacing: 5) {
                            Image(systemName: category.sfSymbol)
                                .font(.system(size: 11))
                                .foregroundStyle(Color(hex: category.hexColor))
                            Text(category.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.35), in: Capsule())
                    }
                }

                Spacer()

                VStack(spacing: 8) {
                    Text(display.primaryLabel)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .tracking(2.0)
                        .foregroundStyle(Color.white.opacity(0.88))

                    Text(event.title)
                        .font(activeFont.font(size: 40, weight: .bold))
                        .tracking(activeFont.tracking(for: 40))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(display.formattedTargetDate)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.75))
                }

                Spacer().frame(height: 12)
            }
            .padding(28)
        }
        .frame(width: 390, height: 520)
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
    }
}
