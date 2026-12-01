import SwiftUI

public struct PreferencesView: View {
    @Environment(UntilStore.self) private var store

    private static let reminderOptions: [(label: String, minutes: Int)] = [
        ("On day", 0),
        ("1 day before", 1440),
        ("1 week before", 10080),
    ]

    private static let hourOptions: [(label: String, hour: Int)] = [
        ("8 AM", 8),
        ("9 AM", 9),
        ("12 PM", 12),
        ("6 PM", 18),
        ("8 PM", 20),
    ]

    public init() {}

    public var body: some View {
        List {
            Section("Event Card Size") {
                Picker("Card Size", selection: Binding(
                    get: { store.settings.eventCardSize },
                    set: { size in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.eventCardSize = size }
                    }
                )) {
                    ForEach(EventCardSize.allCases, id: \.self) { size in
                        Text(size.label).tag(size)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Default Format") {
                Picker("Format", selection: Binding(
                    get: { store.settings.defaultFormat },
                    set: { fmt in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.defaultFormat = fmt }
                    }
                )) {
                    ForEach(CountdownFormat.allCases, id: \.self) { fmt in
                        Text(fmt.label).tag(fmt)
                    }
                }
            }

            Section("Default Typography") {
                Picker("Font Style", selection: Binding(
                    get: { store.settings.defaultFont },
                    set: { fontKey in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.defaultFont = fontKey }
                    }
                )) {
                    ForEach(EventFontKey.allCases, id: \.self) { key in
                        Text(key.label).tag(key)
                    }
                }
            }

            Section("Default Reminders") {
                ForEach(Self.reminderOptions, id: \.minutes) { option in
                    let active = store.settings.defaultReminders.contains(option.minutes)
                    Button {
                        HapticEngine.shared.playSelection()
                        store.updateSettings { s in
                            if active {
                                s.defaultReminders.removeAll { $0 == option.minutes }
                            } else {
                                s.defaultReminders.append(option.minutes)
                            }
                        }
                    } label: {
                        HStack {
                            Text(option.label)
                            Spacer()
                            if active { Image(systemName: "checkmark") }
                        }
                    }
                }
            }

            Section("Reminder Time (All-Day Events)") {
                Picker("Notification Hour", selection: Binding(
                    get: { store.settings.reminderHour },
                    set: { hour in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.reminderHour = hour }
                    }
                )) {
                    ForEach(Self.hourOptions, id: \.hour) { item in
                        Text(item.label).tag(item.hour)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("App Icon Badge (Days Left)") {
                Picker("Badge", selection: Binding(
                    get: { store.settings.appIconBadge },
                    set: { mode in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.appIconBadge = mode }
                    }
                )) {
                    ForEach(AppIconBadgeMode.allCases, id: \.self) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
            }

            Section("Feedback") {
                Toggle("Tactile 3D Haptics", isOn: Binding(
                    get: { store.settings.hapticsEnabled },
                    set: { enabled in
                        store.updateSettings { $0.hapticsEnabled = enabled }
                        if enabled { HapticEngine.shared.playSoftImpact() }
                    }
                ))
            }
        }
        .navigationTitle("Preferences")
        .navigationBarTitleDisplayMode(.inline)
    }
}
