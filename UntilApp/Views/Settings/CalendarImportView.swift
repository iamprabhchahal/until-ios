import SwiftUI

public struct CalendarImportView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var loading = true
    @State private var granted = false
    @State private var items: [DeviceCalendarItem] = []
    @State private var query = ""
    @State private var importedAlertTitle: String?

    public init() {}

    private var filtered: [DeviceCalendarItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter {
            $0.title.lowercased().contains(q) || $0.calendarTitle.lowercased().contains(q)
        }
    }

    public var body: some View {
        Group {
            if loading {
                ProgressView("Loading calendar...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !granted {
                ContentUnavailableView {
                    Label("Calendar Access Needed", systemImage: "calendar.badge.exclamationmark")
                } description: {
                    Text("Allow full calendar access in Settings so Until can turn your upcoming events into countdowns.")
                } actions: {
                    Button("Try Again") {
                        Task { await loadEvents() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if filtered.isEmpty {
                ContentUnavailableView(
                    "No Upcoming Events",
                    systemImage: "calendar",
                    description: Text("No matching events found in the next 2 years.")
                )
            } else {
                List(Array(filtered.enumerated()), id: \.element.id) { index, item in
                    Button {
                        importItem(item, index: index)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text("\(item.calendarTitle) · \(item.startDate.formatted(date: .abbreviated, time: item.isAllDay ? .omitted : .shortened))")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 22))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Search calendar events")
        .navigationTitle("Calendar Import")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadEvents()
        }
        .alert("Imported", isPresented: Binding(
            get: { importedAlertTitle != nil },
            set: { if !$0 { importedAlertTitle = nil } }
        )) {
            Button("Done") { dismiss() }
            Button("Import More", role: .cancel) {}
        } message: {
            Text("\"\(importedAlertTitle ?? "")\" added to your countdowns.")
        }
    }

    private func loadEvents() async {
        loading = true
        let result = await CalendarImportService.loadUpcomingCalendarEvents()
        granted = result.granted
        items = result.items
        loading = false
    }

    private func importItem(_ item: DeviceCalendarItem, index: Int) {
        let preset = GradientPreset.presets[index % GradientPreset.presets.count]
        let categoryId = store.resolveOrCreateCategory(forTitle: item.title)
        let event = CountdownEvent(
            title: item.title,
            targetDate: item.startDate,
            isAllDay: item.isAllDay,
            repeatRule: .none,
            categoryId: categoryId,
            backgroundType: .gradient,
            backgroundValue: preset.serializedValue,
            reminderOffsets: store.settings.defaultReminders
        )
        let created = store.createEvent(event)
        HapticEngine.shared.playSuccess()
        importedAlertTitle = created.title
    }
}
