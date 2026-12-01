import SwiftUI

public struct WidgetsSettingsView: View {
    @Environment(UntilStore.self) private var store
    @State private var syncFeedback: String?

    public init() {}

    public var body: some View {
        let visibleEvents = store.events.filter { !$0.hideFromWidgets }
        let snapshot = CountdownEngine.buildWidgetSnapshot(
            events: store.events,
            now: .now,
            settings: store.settings
        )

        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Widget Timeline")
                        .font(.system(size: 16, weight: .bold))
                    Text("Active target: \(snapshot.title) (\(visibleEvents.count) eligible)")
                        .font(.system(size: 13.5))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)

                Button {
                    store.pushWidgetSnapshotAndReload()
                    HapticEngine.shared.playSuccess()
                    syncFeedback = "WidgetKit timeline reloaded."
                } label: {
                    Label("Sync Widgets Now", systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15.5, weight: .semibold))
                }

                if let syncFeedback {
                    Text(syncFeedback)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
            }

            Section("Widget Design") {
                Picker("Style", selection: Binding(
                    get: { store.settings.widgetStyle },
                    set: { style in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.widgetStyle = style }
                    }
                )) {
                    ForEach(WidgetStyle.allCases, id: \.self) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Featured Countdown") {
                Button {
                    HapticEngine.shared.playSelection()
                    store.pinEventToWidget(nil)
                } label: {
                    HStack {
                        Text("Automatic (Next Upcoming)")
                        Spacer()
                        if store.settings.pinnedWidgetEventId == nil {
                            Image(systemName: "checkmark")
                        }
                    }
                }

                ForEach(visibleEvents) { ev in
                    Button {
                        HapticEngine.shared.playSelection()
                        store.pinEventToWidget(ev.id)
                    } label: {
                        HStack {
                            Text(ev.title)
                            Spacer()
                            if store.settings.pinnedWidgetEventId == ev.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }

            if !store.events.isEmpty {
                Section("Show in Widgets") {
                    ForEach(store.events) { ev in
                        Toggle(ev.title, isOn: Binding(
                            get: { !ev.hideFromWidgets },
                            set: { shown in
                                HapticEngine.shared.playSelection()
                                var copy = ev
                                copy.hideFromWidgets = !shown
                                store.updateEvent(copy)
                            }
                        ))
                    }
                }
            }
        }
        .navigationTitle("iOS Widgets")
        .navigationBarTitleDisplayMode(.inline)
    }
}
