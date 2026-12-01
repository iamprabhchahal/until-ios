import SwiftUI

public struct EventCardView: View {
    public let event: CountdownEvent
    public let category: EventCategory?
    public let cardSize: EventCardSize
    public let globalFormat: CountdownFormat
    public let globalFont: EventFontKey
    public let snippetCount: Int
    public let onTap: () -> Void

    public init(
        event: CountdownEvent,
        category: EventCategory?,
        cardSize: EventCardSize,
        globalFormat: CountdownFormat,
        globalFont: EventFontKey,
        snippetCount: Int,
        onTap: @escaping () -> Void
    ) {
        self.event = event
        self.category = category
        self.cardSize = cardSize
        self.globalFormat = globalFormat
        self.globalFont = globalFont
        self.snippetCount = snippetCount
        self.onTap = onTap
    }

    private var activeFormat: CountdownFormat {
        event.countdownFormat ?? globalFormat
    }

    private var activeFont: EventFontKey {
        event.fontKey ?? globalFont
    }

    private var cardHeight: CGFloat {
        switch cardSize {
        case .large: 256
        case .grid: 208
        case .compact: 108
        }
    }

    private var cornerRadius: CGFloat {
        cardSize == .compact ? 22 : 28
    }

    public var body: some View {
        Button(action: onTap) {
            TimelineView(.periodic(from: .now, by: activeFormat == .liveClock ? 1.0 : 30.0)) { context in
                let display = CountdownEngine.display(
                    for: event,
                    now: context.date,
                    globalFormat: globalFormat
                )

                ZStack {
                    EventBackgroundView(
                        backgroundType: event.backgroundType,
                        backgroundValue: event.backgroundValue,
                        cropScale: event.cropScale,
                        cropOffsetX: event.cropOffsetX,
                        cropOffsetY: event.cropOffsetY,
                        dimOpacity: event.dimOpacity
                    )

                    if cardSize == .compact {
                        compactOverlay(display: display)
                    } else {
                        editorialOverlay(display: display)
                    }
                }
                .frame(height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                )
                .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 8)
            }
        }
        .buttonStyle(TactileButtonStyle(scaleTo: 0.975, haptic: .soft))
    }

    @ViewBuilder
    private func editorialOverlay(display: CountdownDisplay) -> some View {
        let titleSize: CGFloat = cardSize == .grid ? 22 : 30
        VStack(alignment: .leading) {
            HStack {
                if let category {
                    HStack(spacing: 5) {
                        Image(systemName: category.sfSymbol)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(hex: category.hexColor))
                        Text(category.name)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.36), in: Capsule())
                }

                Spacer()

                if snippetCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 10.5))
                        Text("\(snippetCount)")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.36), in: Capsule())
                }
            }

            Spacer()

            VStack(alignment: .center, spacing: 3) {
                Text(display.primaryLabel)
                    .font(.system(size: cardSize == .grid ? 11 : 12.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .tracking(1.6)
                    .foregroundStyle(Color.white.opacity(0.90))
                    .lineLimit(1)

                Text(event.title)
                    .font(activeFont.font(size: titleSize, weight: .bold))
                    .tracking(activeFont.tracking(for: titleSize))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(cardSize == .grid ? 14 : 20)
    }

    @ViewBuilder
    private func compactOverlay(display: CountdownDisplay) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(display.primaryLabel)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .tracking(1.2)
                    .foregroundStyle(Color.white.opacity(0.88))
                    .lineLimit(1)

                Text(event.title)
                    .font(activeFont.font(size: 20, weight: .bold))
                    .tracking(activeFont.tracking(for: 20))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(display.formattedTargetDate)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.74))
                    .lineLimit(1)
            }

            Spacer()

            if snippetCount > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 11))
                    Text("\(snippetCount)")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.36), in: Capsule())
            }
        }
        .padding(.horizontal, 18)
    }
}
