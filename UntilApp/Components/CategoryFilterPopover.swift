import SwiftUI

public struct CategoryFilterPopover: View {
    public let categories: [EventCategory]
    @Binding public var selectedCategoryId: String?
    @Binding public var searchQuery: String
    @Binding public var sortOrder: SortOrder
    public let themeMode: ThemeMode
    public let onOpenCalendar: () -> Void
    public let onDismiss: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    public init(
        categories: [EventCategory],
        selectedCategoryId: Binding<String?>,
        searchQuery: Binding<String>,
        sortOrder: Binding<SortOrder>,
        themeMode: ThemeMode,
        onOpenCalendar: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.categories = categories
        self._selectedCategoryId = selectedCategoryId
        self._searchQuery = searchQuery
        self._sortOrder = sortOrder
        self.themeMode = themeMode
        self.onOpenCalendar = onOpenCalendar
        self.onDismiss = onDismiss
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: themeMode)

        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.textMuted)
                TextField("Search countdowns...", text: $searchQuery)
                    .font(.system(size: 15))
                    .foregroundStyle(palette.text)
                    .textInputAutocapitalization(.never)
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(palette.textMuted)
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .selection))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(palette.surfaceSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text("SORT BY")
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(palette.textMuted)
                    .padding(.leading, 4)

                HStack(spacing: 6) {
                    ForEach(SortOrder.allCases, id: \.self) { order in
                        let active = (sortOrder == order)
                        Button {
                            sortOrder = order
                        } label: {
                            Text(order.label)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(active ? palette.accentText : palette.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    active ? palette.accent : palette.surfaceSubtle,
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(TactileButtonStyle(scaleTo: 0.96, haptic: .selection))
                    }
                }
            }

            Divider()

            ScrollView {
                VStack(spacing: 4) {
                    categoryRow(
                        title: "All events",
                        symbol: "square.grid.2x2",
                        color: palette.text,
                        isSelected: selectedCategoryId == nil,
                        palette: palette
                    ) {
                        selectedCategoryId = nil
                        onDismiss()
                    }

                    ForEach(categories) { category in
                        categoryRow(
                            title: category.name,
                            symbol: category.sfSymbol,
                            color: Color(hex: category.hexColor),
                            isSelected: selectedCategoryId == category.id,
                            palette: palette
                        ) {
                            selectedCategoryId = category.id
                            onDismiss()
                        }
                    }
                }
            }
            .frame(maxHeight: 220)

            Divider()

            Button {
                onDismiss()
                onOpenCalendar()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "calendar")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Countdown Calendar")
                        .font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                }
                .foregroundStyle(palette.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(palette.surfaceSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(TactileButtonStyle(haptic: .soft))
        }
        .padding(16)
        .frame(maxWidth: 340)
        .untilGlass(in: RoundedRectangle(cornerRadius: 26, style: .continuous), interactive: true, themeMode: themeMode)
        .shadow(color: .black.opacity(0.24), radius: 24, x: 0, y: 12)
    }

    @ViewBuilder
    private func categoryRow(
        title: String,
        symbol: String,
        color: Color,
        isSelected: Bool,
        palette: UntilPalette,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 24)

                Text(title)
                    .font(.system(size: 15.5, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(palette.text)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(palette.text)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(
                isSelected ? palette.surfaceSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
        .buttonStyle(TactileButtonStyle(scaleTo: 0.98, haptic: .selection))
    }
}
