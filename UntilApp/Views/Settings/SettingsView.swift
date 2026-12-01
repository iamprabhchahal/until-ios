import SwiftUI

public struct SettingsView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var showExporter = false
    @State private var showImporter = false
    @State private var alertMessage: String?
    @State private var showCalendarSheet = false
    @State private var restoredEventID: String?

    public init() {}

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)

        List {
            Section("Appearance") {
                Picker("Theme", selection: Binding(
                    get: { store.settings.themeMode },
                    set: { mode in
                        HapticEngine.shared.playSelection()
                        store.updateSettings { $0.themeMode = mode }
                    }
                )) {
                    ForEach(ThemeMode.allCases, id: \.self) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Configure") {
                NavigationLink {
                    PreferencesView()
                } label: {
                    Label("Preferences", systemImage: "slider.horizontal.3")
                }

                NavigationLink {
                    WidgetsSettingsView()
                } label: {
                    Label("Widgets", systemImage: "square.grid.2x2")
                }

                NavigationLink {
                    CategoriesSettingsView()
                } label: {
                    Label("Manage Categories", systemImage: "tag")
                }

                Button {
                    showCalendarSheet = true
                } label: {
                    Label("Countdown Calendar", systemImage: "calendar")
                        .foregroundStyle(palette.text)
                }

                NavigationLink {
                    CalendarImportView()
                } label: {
                    Label("Connect your calendar", systemImage: "calendar.badge.plus")
                }
            }

            Section("Backup & Restore") {
                Button {
                    showExporter = true
                } label: {
                    Label("Export Backup JSON", systemImage: "square.and.arrow.up")
                }

                Button {
                    showImporter = true
                } label: {
                    Label("Restore from Backup", systemImage: "arrow.down.doc")
                }
            }

            Section {
                HStack {
                    Text("Events")
                    Spacer()
                    Text("\(store.events.count)").foregroundStyle(palette.textSecondary)
                }
                HStack {
                    Text("Snippets")
                    Spacer()
                    Text("\(store.snippets.count)").foregroundStyle(palette.textSecondary)
                }
                HStack {
                    Text("Categories")
                    Spacer()
                    Text("\(store.categories.count)").foregroundStyle(palette.textSecondary)
                }
            } header: {
                Text("Storage")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .fileExporter(
            isPresented: $showExporter,
            document: UntilBackupDocument(bundle: store.exportBackupBundle()),
            contentType: .json,
            defaultFilename: "until-backup"
        ) { result in
            if case .success = result {
                HapticEngine.shared.playSuccess()
                alertMessage = "Backup saved successfully."
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    let decoder = JSONDecoder()
                    decoder.dateDecodingStrategy = .iso8601
                    if let bundle = try? decoder.decode(BackupBundle.self, from: data) {
                        store.restoreBackupBundle(bundle)
                        HapticEngine.shared.playSuccess()
                        alertMessage = "Restored \(bundle.events.count) events and \(bundle.categories.count) categories."
                    } else {
                        alertMessage = "Selected JSON file is not a valid Until backup."
                    }
                }
            case .failure(let error):
                alertMessage = error.localizedDescription
            }
        }
        .sheet(isPresented: $showCalendarSheet) {
            CalendarScreenView { id in
                showCalendarSheet = false
                restoredEventID = id
            }
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { restoredEventID != nil },
                set: { if !$0 { restoredEventID = nil } }
            )
        ) {
            if let restoredEventID {
                EventDetailView(eventID: restoredEventID)
            }
        }
        .alert("Until", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }
}
