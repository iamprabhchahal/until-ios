import SwiftUI

public enum FeedTab: String, CaseIterable, Sendable {
    case previous
    case upcoming

    public var label: String {
        switch self {
        case .previous: "Previous"
        case .upcoming: "Upcoming"
        }
    }
}

public struct SegmentedPillView: View {
    @Binding public var selection: FeedTab
    public let themeMode: ThemeMode
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var pillNamespace

    public init(selection: Binding<FeedTab>, themeMode: ThemeMode) {
        self._selection = selection
        self.themeMode = themeMode
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: themeMode)
        HStack(spacing: 4) {
            ForEach(FeedTab.allCases, id: \.self) { tab in
                let isSelected = (selection == tab)
                Button {
                    withAnimation(.snappy(duration: 0.28, extraBounce: 0.0)) {
                        selection = tab
                    }
                } label: {
                    Text(tab.label)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(isSelected ? palette.accentText : palette.textSecondary)
                        .frame(minWidth: 108, minHeight: 40)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(palette.accent)
                                    .matchedGeometryEffect(id: "segmentedThumb", in: pillNamespace)
                            }
                        }
                }
                .buttonStyle(TactileButtonStyle(scaleTo: 0.96, haptic: .selection))
            }
        }
        .padding(5)
        .untilGlass(in: Capsule(), interactive: true, themeMode: themeMode)
        .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 8)
    }
}
