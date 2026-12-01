import PhotosUI
import SwiftUI

public struct CreateEventView: View {
    private enum Step: Int, CaseIterable {
        case name = 0
        case date = 1
        case background = 2
        case crop = 3
        case done = 4
    }

    private struct VibePreset: Identifiable {
        let id: String
        let label: String
        let query: String
    }

    private static let vibePresets: [VibePreset] = [
        VibePreset(id: "event", label: "For this event", query: ""),
        VibePreset(id: "minimal", label: "Minimal", query: "minimalist aesthetic architecture"),
        VibePreset(id: "nature", label: "Nature", query: "misty mountains pine forest"),
        VibePreset(id: "travel", label: "Travel", query: "scenic horizon wanderlust aerial"),
        VibePreset(id: "architecture", label: "Architecture", query: "modern concrete shadow sunlight"),
        VibePreset(id: "night", label: "Night Sky", query: "starry night aurora cosmos"),
        VibePreset(id: "ocean", label: "Ocean", query: "calm aerial ocean waves"),
        VibePreset(id: "warm", label: "Golden Hour", query: "warm golden sunset clouds"),
    ]

    private static let reminderPresets: [(label: String, minutes: Int)] = [
        ("On day", 0),
        ("1 day before", 1440),
        ("1 week before", 10080),
    ]

    @Environment(UntilStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var step: Step = .name

    // Step 1
    @State private var title = ""
    @State private var showCalendarImport = false

    // Step 2
    @State private var targetDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now
    @State private var isAllDay = true
    @State private var repeatEnabled = false
    @State private var repeatRule: RepeatRule = .yearly
    @State private var reminderOffsets: [Int] = []

    // Step 3
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var searchQuery = ""
    @State private var searchResults: [PhotoSearchResult] = []
    @State private var searching = false
    @State private var searchError: String?
    @State private var searchTask: Task<Void, Never>?
    @State private var showColorSheet = false

    // Step 4
    @State private var pendingImage: UIImage?
    @State private var pendingRemoteURL: URL?
    @State private var pendingAuthor: String?
    @State private var savingPhoto = false

    // Step 5
    @State private var createdEvent: CountdownEvent?
    @State private var showFontSheet = false
    @State private var showCategorySheet = false
    @State private var shareImage: UIImage?
    @State private var showShareSheet = false

    public init() {}

    private var detectedCategory: CategorySuggestion? {
        AutoCategoryDetector.detect(from: title)
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)

        ZStack {
            palette.background.ignoresSafeArea()

            if step == .crop, let pendingImage {
                PhotoCropperView(
                    image: pendingImage,
                    previewTitle: title,
                    previewSubtitle: "COUNTDOWN PREVIEW",
                    fontKey: store.settings.defaultFont,
                    themeMode: store.settings.themeMode,
                    onCancel: {
                        step = .background
                    },
                    onConfirm: { scale, offsetX, offsetY, dim in
                        Task {
                            await saveFramedPhotoAndFinish(
                                image: pendingImage,
                                scale: scale,
                                offsetX: offsetX,
                                offsetY: offsetY,
                                dimOpacity: dim
                            )
                        }
                    }
                )
            } else if step == .done, let created = currentCreatedEvent {
                doneView(event: created, palette: palette)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            } else {
                VStack(spacing: 0) {
                    wizardHeader(palette: palette)

                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { idx in
                            Capsule()
                                .fill(idx <= step.rawValue ? palette.accent : palette.surfaceSubtle)
                                .frame(height: 4)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.bottom, 12)

                    switch step {
                    case .name:
                        nameStepView(palette: palette)
                    case .date:
                        dateStepView(palette: palette)
                    case .background:
                        backgroundStepView(palette: palette)
                    case .crop, .done:
                        EmptyView()
                    }
                }
            }

            if savingPhoto {
                Color.black.opacity(0.56).ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView().tint(.white)
                    Text("Preparing background...")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .onAppear {
            if reminderOffsets.isEmpty {
                reminderOffsets = store.settings.defaultReminders
            }
        }
        .onDisappear {
            searchTask?.cancel()
        }
        .sheet(isPresented: $showCalendarImport) {
            NavigationStack {
                CalendarImportView()
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraPickerView { captured in
                pendingImage = captured
                pendingRemoteURL = nil
                pendingAuthor = nil
                step = .crop
            }
        }
        .sheet(isPresented: $showColorSheet) {
            solidColorPickerSheet(palette: palette)
        }
        .sheet(isPresented: $showFontSheet) {
            if let ev = currentCreatedEvent {
                fontPickerSheet(event: ev, palette: palette)
            }
        }
        .sheet(isPresented: $showCategorySheet) {
            if let ev = currentCreatedEvent {
                categoryPickerSheet(event: ev, palette: palette)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let shareImage {
                ActivityShareSheet(activityItems: [shareImage])
            }
        }
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    pendingImage = image
                    pendingRemoteURL = nil
                    pendingAuthor = nil
                    step = .crop
                }
            }
        }
    }

    private var currentCreatedEvent: CountdownEvent? {
        guard let id = createdEvent?.id else { return nil }
        return store.events.first(where: { $0.id == id }) ?? createdEvent
    }

    @ViewBuilder
    private func wizardHeader(palette: UntilPalette) -> some View {
        HStack {
            Button {
                switch step {
                case .name: dismiss()
                case .date: step = .name
                case .background: step = .date
                case .crop: step = .background
                case .done: dismiss()
                }
            } label: {
                Image(systemName: step == .name ? "xmark" : "arrow.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(palette.text)
                    .frame(width: 44, height: 44)
                    .untilGlass(in: Circle(), themeMode: store.settings.themeMode)
            }
            .buttonStyle(TactileButtonStyle(haptic: .soft))

            Spacer()

            Text(step == .name ? "Add event" : step == .date ? "Add date" : "Add background")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(palette.text)

            Spacer()

            if step == .name {
                Button {
                    showCalendarImport = true
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.text)
                        .frame(width: 44, height: 44)
                        .untilGlass(in: Circle(), themeMode: store.settings.themeMode)
                }
                .buttonStyle(TactileButtonStyle(haptic: .soft))
            } else {
                Spacer().frame(width: 44)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private func nameStepView(palette: UntilPalette) -> some View {
        let canContinue = !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        VStack(alignment: .leading) {
            Spacer()

            VStack(alignment: .leading, spacing: 14) {
                Text("Give your event a name")
                    .font(.system(size: 26, weight: .bold))
                    .tracking(-0.4)
                    .foregroundStyle(palette.text)

                HStack {
                    TextField("Add Title", text: $title)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(palette.text)
                        .submitLabel(.next)
                        .onChange(of: title) { _, newValue in
                            if newValue.count > 40 {
                                title = String(newValue.prefix(40))
                            }
                        }
                        .onSubmit {
                            if canContinue {
                                step = .date
                            }
                        }

                    Text("\(title.count)/40")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(palette.textMuted)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 1)
                )

                if let detectedCategory {
                    HStack(spacing: 8) {
                        Image(systemName: detectedCategory.sfSymbol)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Color(hex: detectedCategory.hexColor))
                        Text("Auto-category:")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.textSecondary)
                        + Text(" \(detectedCategory.name)")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.text)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(palette.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(palette.border, lineWidth: 0.75))
                }
            }
            .padding(.horizontal, 22)

            Spacer()

            Button {
                step = .date
            } label: {
                Text("Continue")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(canContinue ? palette.accentText : palette.textMuted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(canContinue ? palette.accent : palette.surfaceSubtle, in: Capsule())
            }
            .disabled(!canContinue)
            .buttonStyle(TactileButtonStyle(haptic: .soft))
            .padding(.horizontal, 22)
            .padding(.bottom, 18)
        }
    }

    @ViewBuilder
    private func dateStepView(palette: UntilPalette) -> some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    VStack(spacing: 10) {
                        DatePicker(
                            "Event Date",
                            selection: $targetDate,
                            displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                    }
                    .padding(14)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(palette.border, lineWidth: 0.75)
                    )

                    VStack(spacing: 0) {
                        Toggle(isOn: $isAllDay) {
                            Text("All Day")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(palette.text)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .onChange(of: isAllDay) { _, _ in
                            HapticEngine.shared.playSelection()
                        }

                        Divider().padding(.horizontal, 16)

                        Toggle(isOn: $repeatEnabled) {
                            Text("Repeats")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(palette.text)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .onChange(of: repeatEnabled) { _, _ in
                            HapticEngine.shared.playSelection()
                        }

                        if repeatEnabled {
                            HStack(spacing: 8) {
                                ForEach([RepeatRule.weekly, .monthly, .yearly], id: \.self) { rule in
                                    let active = (repeatRule == rule)
                                    Button {
                                        repeatRule = rule
                                    } label: {
                                        Text(rule.shortLabel)
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(active ? palette.accentText : palette.text)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(active ? palette.accent : palette.surfaceSubtle, in: Capsule())
                                    }
                                    .buttonStyle(TactileButtonStyle(haptic: .selection))
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 14)
                        }
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(palette.border, lineWidth: 0.75)
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Reminders")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.text)

                        HStack(spacing: 8) {
                            ForEach(Self.reminderPresets, id: \.minutes) { preset in
                                let active = reminderOffsets.contains(preset.minutes)
                                Button {
                                    if active {
                                        reminderOffsets.removeAll { $0 == preset.minutes }
                                    } else {
                                        reminderOffsets.append(preset.minutes)
                                    }
                                } label: {
                                    Text(preset.label)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(active ? palette.accentText : palette.text)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(active ? palette.accent : palette.surfaceSubtle, in: Capsule())
                                }
                                .buttonStyle(TactileButtonStyle(haptic: .selection))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(palette.border, lineWidth: 0.75)
                    )
                }
                .padding(18)
            }

            Button {
                let initial = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? title.trimmingCharacters(in: .whitespacesAndNewlines)
                    : searchQuery
                searchQuery = initial
                step = .background
                runWallpaperSearch(query: initial)
            } label: {
                Text("Continue")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(palette.accentText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(palette.accent, in: Capsule())
            }
            .buttonStyle(TactileButtonStyle(haptic: .soft))
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
        }
    }

    @ViewBuilder
    private func backgroundStepView(palette: UntilPalette) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Library + Camera
                VStack(alignment: .leading, spacing: 12) {
                    Text("Your Photos")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(palette.text)

                    HStack(spacing: 10) {
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            Label("Photo Library", systemImage: "photo.on.rectangle")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(palette.accentText)
                                .padding(.horizontal, 18)
                                .frame(height: 44)
                                .background(palette.accent, in: Capsule())
                        }

                        Button {
                            showCamera = true
                        } label: {
                            Label("Camera", systemImage: "camera")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.text)
                                .padding(.horizontal, 18)
                                .frame(height: 44)
                                .background(palette.surfaceSubtle, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 0.75)
                )

                // Curated Gradients & Solid Colors
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Colours & Gradients")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(palette.text)
                        Spacer()
                        Button {
                            showColorSheet = true
                        } label: {
                            Text("Solid")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(palette.accentText)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(palette.accent, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(GradientPreset.presets) { preset in
                                Button {
                                    HapticEngine.shared.playSelection()
                                    finalizeCreate(
                                        backgroundType: .gradient,
                                        backgroundValue: preset.serializedValue,
                                        attribution: nil,
                                        cropScale: 1.0,
                                        cropOffsetX: 0.0,
                                        cropOffsetY: 0.0,
                                        dimOpacity: 0.28
                                    )
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        LinearGradient(
                                            colors: [Color(hex: preset.startHex), Color(hex: preset.endHex)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                        Text(preset.name)
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(10)
                                    }
                                    .frame(width: 104, height: 140)
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                                .buttonStyle(TactileButtonStyle(scaleTo: 0.96, haptic: .selection))
                            }
                        }
                    }
                }
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 0.75)
                )

                // Unsplash Wallpaper Picker (2-Column Editorial Portrait Grid)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Unsplash Wallpapers")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(palette.text)
                            Text("Curated portrait photography")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.textMuted)
                        }
                        Spacer()
                        Button {
                            runWallpaperSearch(query: searchQuery)
                        } label: {
                            Text("Search")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(palette.accentText)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(palette.accent, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(palette.textMuted)
                        TextField("Search Unsplash (e.g. Kyoto, alpine sunset)", text: $searchQuery)
                            .font(.system(size: 14.5))
                            .foregroundStyle(palette.text)
                            .submitLabel(.search)
                            .onSubmit {
                                runWallpaperSearch(query: searchQuery)
                            }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(palette.surfaceSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Self.vibePresets) { vibe in
                                let target = vibe.id == "event"
                                    ? title.trimmingCharacters(in: .whitespacesAndNewlines)
                                    : vibe.query
                                let active = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == target.lowercased()
                                Button {
                                    searchQuery = target
                                    runWallpaperSearch(query: target)
                                } label: {
                                    Text(vibe.label)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(active ? palette.accentText : palette.textSecondary)
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 8)
                                        .background(active ? palette.accent : palette.surfaceSubtle, in: Capsule())
                                }
                                .buttonStyle(TactileButtonStyle(haptic: .selection))
                            }
                        }
                    }

                    if searching {
                        ProgressView("Searching Unsplash...")
                            .frame(maxWidth: .infinity)
                            .frame(height: 180)
                    } else if let searchError {
                        Text(searchError)
                            .font(.system(size: 13))
                            .foregroundStyle(palette.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                    } else if searchResults.isEmpty {
                        Text("No wallpapers found. Try another keyword or mood preset.")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                    } else {
                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)],
                            spacing: 10
                        ) {
                            ForEach(searchResults) { item in
                                Button {
                                    Task {
                                        await selectRemoteWallpaper(item)
                                    }
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        AsyncImage(url: item.thumbURL) { phase in
                                            switch phase {
                                            case .success(let image):
                                                image
                                                    .resizable()
                                                    .scaledToFill()
                                            default:
                                                Color(hex: "#1E1E24")
                                            }
                                        }
                                        .frame(height: 210)
                                        .frame(maxWidth: .infinity)
                                        .clipped()

                                        LinearGradient(
                                            colors: [Color.clear, Color.black.opacity(0.65)],
                                            startPoint: .center,
                                            endPoint: .bottom
                                        )

                                        Text(item.author)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(.white.opacity(0.9))
                                            .lineLimit(1)
                                            .padding(.horizontal, 10)
                                            .padding(.bottom, 8)
                                    }
                                    .frame(height: 210)
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                                .buttonStyle(TactileButtonStyle(scaleTo: 0.97, haptic: .selection))
                            }
                        }
                    }
                }
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: 0.75)
                )
            }
            .padding(16)
        }
    }

    @ViewBuilder
    private func doneView(event: CountdownEvent, palette: UntilPalette) -> some View {
        let display = CountdownEngine.display(for: event, now: .now, globalFormat: store.settings.defaultFormat)
        let activeFont = event.fontKey ?? store.settings.defaultFont

        VStack(spacing: 24) {
            Spacer()

            Text("Created")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.textSecondary)

            ZStack {
                EventBackgroundView(
                    backgroundType: event.backgroundType,
                    backgroundValue: event.backgroundValue,
                    cropScale: event.cropScale,
                    cropOffsetX: event.cropOffsetX,
                    cropOffsetY: event.cropOffsetY,
                    dimOpacity: event.dimOpacity
                )

                VStack(spacing: 6) {
                    Spacer()
                    Text(display.primaryLabel)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .tracking(1.6)
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text(event.title)
                        .font(activeFont.font(size: 38, weight: .bold))
                        .tracking(activeFont.tracking(for: 38))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
            }
            .frame(height: 360)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .shadow(color: .black.opacity(0.22), radius: 20, x: 0, y: 12)
            .padding(.horizontal, 22)

            HStack(spacing: 20) {
                quickAction(icon: "textformat", label: "Font", palette: palette) {
                    showFontSheet = true
                }
                quickAction(icon: event.isPinnedWidget ? "pin.fill" : "pin", label: "Widget", palette: palette) {
                    store.pinEventToWidget(event.isPinnedWidget ? nil : event.id)
                    HapticEngine.shared.playRigidImpact()
                }
                quickAction(icon: "tag", label: "Category", palette: palette) {
                    showCategorySheet = true
                }
                quickAction(icon: "square.and.arrow.up", label: "Share", palette: palette) {
                    renderShareCard(for: event, display: display, activeFont: activeFont)
                }
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(palette.accentText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(palette.accent, in: Capsule())
            }
            .buttonStyle(TactileButtonStyle(haptic: .soft))
            .padding(.horizontal, 22)
            .padding(.bottom, 20)
        }
    }

    @ViewBuilder
    private func quickAction(icon: String, label: String, palette: UntilPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(palette.text)
                    .frame(width: 52, height: 52)
                    .background(palette.surface, in: Circle())
                    .overlay(Circle().strokeBorder(palette.border, lineWidth: 0.75))
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
            }
        }
        .buttonStyle(TactileButtonStyle(haptic: .soft))
    }

    private func runWallpaperSearch(query: String) {
        searchTask?.cancel()
        searching = true
        searchError = nil
        searchTask = Task {
            do {
                let results = try await PhotoSearchService.searchLiveWallpapers(rawQuery: query)
                guard !Task.isCancelled else { return }
                searchResults = results
                searching = false
            } catch {
                guard !Task.isCancelled else { return }
                searching = false
                searchError = "Could not load Unsplash wallpapers right now. Check connection or pick from your library."
            }
        }
    }

    private func selectRemoteWallpaper(_ item: PhotoSearchResult) async {
        savingPhoto = true
        defer { savingPhoto = false }
        PhotoSearchService.trackUnsplashDownloadIfNeeded(item)
        do {
            let (data, _) = try await URLSession.shared.data(from: item.fullURL)
            if let img = UIImage(data: data) {
                pendingImage = img
                pendingRemoteURL = item.fullURL
                pendingAuthor = "\(item.author) • \(item.source)"
                step = .crop
            }
        } catch {
            searchError = "Could not download the selected photo."
        }
    }

    private func saveFramedPhotoAndFinish(
        image: UIImage,
        scale: Double,
        offsetX: Double,
        offsetY: Double,
        dimOpacity: Double
    ) async {
        savingPhoto = true
        defer { savingPhoto = false }
        do {
            let fileName: String
            if let jpegData = image.jpegData(compressionQuality: 0.88) {
                fileName = try MediaStorage.saveImageData(jpegData)
            } else if let remoteURL = pendingRemoteURL {
                fileName = try await MediaStorage.downloadAndSaveRemoteImage(from: remoteURL)
            } else {
                return
            }
            finalizeCreate(
                backgroundType: .photo,
                backgroundValue: fileName,
                attribution: pendingAuthor,
                cropScale: scale,
                cropOffsetX: offsetX,
                cropOffsetY: offsetY,
                dimOpacity: dimOpacity
            )
        } catch {
            searchError = "Could not save photo to local library."
        }
    }

    private func finalizeCreate(
        backgroundType: BackgroundType,
        backgroundValue: String,
        attribution: String?,
        cropScale: Double,
        cropOffsetX: Double,
        cropOffsetY: Double,
        dimOpacity: Double
    ) {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var normalizedDate = targetDate
        if isAllDay {
            normalizedDate = Calendar.current.startOfDay(for: targetDate)
        }
        let categoryId = store.resolveOrCreateCategory(forTitle: cleanTitle)
        let event = CountdownEvent(
            title: cleanTitle,
            targetDate: normalizedDate,
            isAllDay: isAllDay,
            repeatRule: repeatEnabled ? repeatRule : .none,
            categoryId: categoryId,
            backgroundType: backgroundType,
            backgroundValue: backgroundValue,
            photoAttribution: attribution,
            cropScale: cropScale,
            cropOffsetX: cropOffsetX,
            cropOffsetY: cropOffsetY,
            dimOpacity: dimOpacity,
            reminderOffsets: reminderOffsets
        )
        let created = store.createEvent(event)
        withAnimation(.spring(duration: 0.34, bounce: 0.0)) {
            createdEvent = created
            step = .done
        }
        HapticEngine.shared.playRevealPulse()
    }

    private func renderShareCard(for event: CountdownEvent, display: CountdownDisplay, activeFont: EventFontKey) {
        let cat = event.categoryId.flatMap { cid in store.categories.first(where: { $0.id == cid }) }
        let renderer = ImageRenderer(
            content: ShareCardView(event: event, category: cat, display: display, activeFont: activeFont)
        )
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            shareImage = uiImage
            showShareSheet = true
        }
    }

    @ViewBuilder
    private func solidColorPickerSheet(palette: UntilPalette) -> some View {
        NavigationStack {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 14)], spacing: 14) {
                ForEach(SolidColorSwatches.all, id: \.self) { hex in
                    Button {
                        showColorSheet = false
                        finalizeCreate(
                            backgroundType: .solid,
                            backgroundValue: hex,
                            attribution: nil,
                            cropScale: 1.0,
                            cropOffsetX: 0.0,
                            cropOffsetY: 0.0,
                            dimOpacity: 0.22
                        )
                    } label: {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(hex: hex))
                            .frame(height: 68)
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .selection))
                }
            }
            .padding(20)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Pick Solid Colour")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    @ViewBuilder
    private func fontPickerSheet(event: CountdownEvent, palette: UntilPalette) -> some View {
        NavigationStack {
            List {
                ForEach(EventFontKey.allCases, id: \.self) { fontKey in
                    Button {
                        var copy = event
                        copy.fontKey = fontKey
                        store.updateEvent(copy)
                        HapticEngine.shared.playSelection()
                        showFontSheet = false
                    } label: {
                        HStack {
                            Text(fontKey.label)
                                .font(fontKey.font(size: 17, weight: .bold))
                                .foregroundStyle(palette.text)
                            Spacer()
                            if (event.fontKey ?? store.settings.defaultFont) == fontKey {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(palette.text)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Title Font")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }

    @ViewBuilder
    private func categoryPickerSheet(event: CountdownEvent, palette: UntilPalette) -> some View {
        NavigationStack {
            List {
                Button {
                    var copy = event
                    copy.categoryId = nil
                    store.updateEvent(copy)
                    showCategorySheet = false
                } label: {
                    HStack {
                        Text("None")
                            .foregroundStyle(palette.text)
                        Spacer()
                        if event.categoryId == nil {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                ForEach(store.categories) { cat in
                    Button {
                        var copy = event
                        copy.categoryId = cat.id
                        store.updateEvent(copy)
                        showCategorySheet = false
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: cat.sfSymbol)
                                .foregroundStyle(Color(hex: cat.hexColor))
                            Text(cat.name)
                                .foregroundStyle(palette.text)
                            Spacer()
                            if event.categoryId == cat.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Category")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}
