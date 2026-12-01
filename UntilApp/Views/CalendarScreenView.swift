import SwiftUI

public struct CalendarScreenView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    public let onSelectEvent: (String) -> Void

    @State private var cursorMonth: Date
    @State private var selectedDay: Date

    private static let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    public init(onSelectEvent: @escaping (String) -> Void) {
        self.onSelectEvent = onSelectEvent
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let comps = cal.dateComponents([.year, .month], from: today)
        let firstOfMonth = cal.date(from: comps) ?? today
        self._cursorMonth = State(initialValue: firstOfMonth)
        self._selectedDay = State(initialValue: today)
    }

    private var monthCells: [Date?] {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: cursorMonth)
        guard let firstDay = cal.date(from: comps),
              let range = cal.range(of: .day, in: .month, for: firstDay) else {
            return []
        }
        let weekday = cal.component(.weekday, from: firstDay) // 1..7
        var cells: [Date?] = Array(repeating: nil, count: weekday - 1)
        for day in range {
            if let date = cal.date(bySetting: .day, value: day, of: firstDay) {
                cells.append(cal.startOfDay(for: date))
            }
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    private var monthLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: cursorMonth)
    }

    private func eventsOnDay(_ day: Date) -> [CountdownEvent] {
        store.events.filter { CountdownEngine.eventOccurs($0, onDay: day) }
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        let dayEvents = eventsOnDay(selectedDay)

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Calendar Card
                    VStack(spacing: 14) {
                        HStack {
                            Button { shiftMonth(-1) } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(palette.text)
                                    .frame(width: 36, height: 36)
                                    .background(palette.surfaceSubtle, in: Circle())
                            }
                            .buttonStyle(TactileButtonStyle(haptic: .selection))

                            Spacer()

                            Text(monthLabel)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(palette.text)

                            Spacer()

                            Button { shiftMonth(1) } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(palette.text)
                                    .frame(width: 36, height: 36)
                                    .background(palette.surfaceSubtle, in: Circle())
                            }
                            .buttonStyle(TactileButtonStyle(haptic: .selection))
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                            ForEach(Self.weekdays, id: \.self) { wd in
                                Text(wd)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.textMuted)
                            }

                            ForEach(Array(monthCells.enumerated()), id: \.offset) { _, date in
                                if let date {
                                    let isSelected = cal.isDate(date, inSameDayAs: selectedDay)
                                    let isToday = cal.isDate(date, inSameDayAs: today)
                                    let hits = eventsOnDay(date)

                                    Button {
                                        selectedDay = date
                                    } label: {
                                        VStack(spacing: 3) {
                                            Text("\(cal.component(.day, from: date))")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(isSelected ? palette.accentText : palette.text)
                                                .frame(width: 34, height: 34)
                                                .background {
                                                    if isSelected {
                                                        Circle().fill(palette.accent)
                                                    } else if isToday {
                                                        Circle().strokeBorder(palette.accent, lineWidth: 1.5)
                                                    }
                                                }

                                            HStack(spacing: 3) {
                                                ForEach(hits.prefix(3)) { ev in
                                                    let color = ev.categoryId
                                                        .flatMap { cid in store.categories.first(where: { $0.id == cid }) }
                                                        .map { Color(hex: $0.hexColor) } ?? palette.accent
                                                    Circle()
                                                        .fill(color)
                                                        .frame(width: 5, height: 5)
                                                }
                                            }
                                            .frame(height: 6)
                                        }
                                    }
                                    .buttonStyle(TactileButtonStyle(scaleTo: 0.92, haptic: .selection))
                                } else {
                                    Color.clear.frame(height: 44)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(palette.border, lineWidth: 0.75)
                    )

                    // Selected Day Events
                    VStack(alignment: .leading, spacing: 8) {
                        Text(selectedDay.formatted(date: .abbreviated, time: .omitted).uppercased())
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(palette.textSecondary)
                            .padding(.leading, 6)

                        if dayEvents.isEmpty {
                            Text("No countdowns on this day.")
                                .font(.system(size: 14))
                                .foregroundStyle(palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(20)
                                .background(palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(dayEvents.enumerated()), id: \.element.id) { idx, ev in
                                    let cat = ev.categoryId.flatMap { cid in store.categories.first(where: { $0.id == cid }) }
                                    let display = CountdownEngine.display(for: ev, now: .now, globalFormat: store.settings.defaultFormat)

                                    if idx > 0 { Divider().padding(.horizontal, 14) }
                                    Button {
                                        onSelectEvent(ev.id)
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: cat?.sfSymbol ?? "sparkles")
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(.white)
                                                .frame(width: 34, height: 34)
                                                .background(
                                                    cat.map { Color(hex: $0.hexColor) } ?? palette.textMuted,
                                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                )

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(ev.title)
                                                    .font(.system(size: 15.5, weight: .semibold))
                                                    .foregroundStyle(palette.text)
                                                Text(display.primaryLabel)
                                                    .font(.system(size: 12.5, weight: .medium))
                                                    .foregroundStyle(palette.textSecondary)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(palette.textMuted)
                                        }
                                        .padding(14)
                                    }
                                    .buttonStyle(TactileButtonStyle(scaleTo: 0.98, haptic: .soft))
                                }
                            }
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                }
                .padding(16)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Today") {
                        let comps = cal.dateComponents([.year, .month], from: today)
                        cursorMonth = cal.date(from: comps) ?? today
                        selectedDay = today
                        HapticEngine.shared.playSelection()
                    }
                }
            }
        }
    }

    private func shiftMonth(_ delta: Int) {
        let cal = Calendar.current
        if let next = cal.date(byAdding: .month, value: delta, to: cursorMonth) {
            cursorMonth = next
            selectedDay = next
        }
    }
}
