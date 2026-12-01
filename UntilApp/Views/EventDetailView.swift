import PhotosUI
import SwiftUI

public struct EventDetailView: View {
    private enum ActiveEditModal: Identifiable {
        case title
        case date
        case format
        case category
        case font
        case reminders
        case background

        var id: String {
            switch self {
            case .title: "title"
            case .date: "date"
            case .format: "format"
            case .category: "category"
            case .font: "font"
            case .reminders: "reminders"
            case .background: "background"
            }
        }
    }

    @Environment(UntilStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    public let eventID: String

    @State private var showActionMenu = false
    @State private var showSnippets = false
    @State private var drawerDragY: CGFloat = 0
    @State private var activeModal: ActiveEditModal?
    @State private var showCropper = false
    @State private var showDeleteConfirm = false
    @State private var shareImage: UIImage?
    @State private var showShareSheet = false
    @State private var viewportSize: CGSize = CGSize(width: 393, height: 852)

    // Edit form states
    @State private var draftTitle = ""
    @State private var draftDate = Date.now
    @State private var draftAllDay = true
    @State private var draftRepeat: RepeatRule = .none
    @State private var draftReminders: [Int] = []
    @State private var pickerItem: PhotosPickerItem?

    // Unsplash search inside Change Background sheet
    @State private var bgSearchQuery = ""
    @State private var bgSearchResults: [PhotoSearchResult] = []
    @State private var bgSearching = false
    @State private var bgSavingPhoto = false

    public init(eventID: String) {
        self.eventID = eventID
    }

    private var event: CountdownEvent? {
        store.events.first(where: { $0.id == eventID })
    }

    private var drawerHeight: CGFloat {
        min(660, viewportSize.height * 0.78)
    }

    private var drawerProgress: Double {
        let openY = showSnippets ? drawerDragY : drawerHeight + drawerDragY
        let clamped = min(drawerHeight, max(0, openY))
        return 1.0 - Double(clamped / drawerHeight)
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)

        if let ev = event {
            let activeFormat = ev.countdownFormat ?? store.settings.defaultFormat
            let activeFont = ev.fontKey ?? store.settings.defaultFont
            let category = ev.categoryId.flatMap { cid in store.categories.first(where: { $0.id == cid }) }
            let snippetCount = store.snippetCount(for: ev.id)

            ZStack {
                Color.black.ignoresSafeArea()

                TimelineView(.periodic(from: .now, by: activeFormat == .liveClock ? 1.0 : 30.0)) { context in
                    let display = CountdownEngine.display(
                        for: ev,
                        now: context.date,
                        globalFormat: store.settings.defaultFormat
                    )

                    ZStack {
                        // Swipe-up gesture is ONLY on the background + hero text layer so buttons above NEVER lose taps
                        ZStack {
                            EventBackgroundView(
                                backgroundType: ev.backgroundType,
                                backgroundValue: ev.backgroundValue,
                                cropScale: ev.cropScale,
                                cropOffsetX: ev.cropOffsetX,
                                cropOffsetY: ev.cropOffsetY,
                                dimOpacity: ev.dimOpacity
                            )
                            .ignoresSafeArea()

                            VStack(spacing: 8) {
                                Spacer()

                                if let category {
                                    HStack(spacing: 6) {
                                        Image(systemName: category.sfSymbol)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Color(hex: category.hexColor))
                                        Text(category.name)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.white)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.38), in: Capsule())
                                    .padding(.bottom, 6)
                                }

                                Text(display.primaryLabel)
                                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .tracking(2.0)
                                    .foregroundStyle(Color.white.opacity(0.92))

                                Text(ev.title)
                                    .font(activeFont.font(size: 46, weight: .bold))
                                    .tracking(activeFont.tracking(for: 46))
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)

                                Text(display.formattedTargetDate)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.80))

                                if let attr = ev.photoAttribution, !attr.isEmpty {
                                    Text(attr)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color.white.opacity(0.55))
                                        .padding(.top, 2)
                                }

                                Spacer()
                            }
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 24)
                                .onChanged { value in
                                    guard !showSnippets, abs(value.translation.height) > abs(value.translation.width) else { return }
                                    if value.translation.height < 0 {
                                        drawerDragY = value.translation.height
                                    }
                                }
                                .onEnded { value in
                                    guard !showSnippets else { return }
                                    if value.translation.height < -60 || value.velocity.height < -480 {
                                        HapticEngine.shared.playSoftImpact()
                                        withAnimation(.spring(duration: 0.30, bounce: 0.12)) {
                                            drawerDragY = 0
                                            showSnippets = true
                                        }
                                    } else {
                                        withAnimation(.spring(duration: 0.22)) {
                                            drawerDragY = 0
                                        }
                                    }
                                }
                        )
                    }
                    .overlay(alignment: .top) {
                        HStack {
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .untilGlass(in: Circle(), themeMode: .dark)
                            }
                            .buttonStyle(TactileButtonStyle(haptic: .light))

                            Spacer()

                            HStack(spacing: 10) {
                                Button {
                                    renderShareCard(event: ev, category: category, display: display, activeFont: activeFont)
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .untilGlass(in: Circle(), themeMode: .dark)
                                }
                                .buttonStyle(TactileButtonStyle(haptic: .soft))

                                Button {
                                    let opening = !showActionMenu
                                    if opening {
                                        HapticEngine.shared.playSoftImpact()
                                    } else {
                                        HapticEngine.shared.playLightImpact()
                                    }
                                    withAnimation(.spring(duration: 0.24, bounce: 0.0)) {
                                        showActionMenu.toggle()
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .untilGlass(in: Circle(), themeMode: .dark)
                                }
                                .buttonStyle(TactileButtonStyle(haptic: .none))
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                    }
                    .overlay(alignment: .bottom) {
                        Button {
                            HapticEngine.shared.playSoftImpact()
                            withAnimation(.spring(duration: 0.30, bounce: 0.0)) {
                                drawerDragY = 0
                                showSnippets = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 12, weight: .bold))
                                Text(snippetCount > 0 ? "Snippets (\(snippetCount))" : "Pull up for Snippets")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(height: 44)
                            .untilGlass(in: Capsule(), themeMode: .dark)
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .none))
                        .padding(.bottom, 22)
                    }
                    .scaleEffect(1.0 - (0.05 * drawerProgress))
                    .clipShape(RoundedRectangle(cornerRadius: 28 * drawerProgress, style: .continuous))
                }

                // Origin-Anchored Enlarged "..." Action Menu
                if showActionMenu {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.easeOut(duration: 0.14)) {
                                showActionMenu = false
                            }
                        }
                        .zIndex(19)
                        .transition(.opacity)

                    VStack {
                        HStack {
                            Spacer()
                            actionMenuCard(event: ev, palette: palette)
                                .padding(.top, 60)
                                .padding(.trailing, 18)
                        }
                        Spacer()
                    }
                    .zIndex(20)
                    .transition(.scale(scale: 0.88, anchor: .topTrailing).combined(with: .opacity))
                }

                // Snippets Drawer
                if showSnippets {
                    Color.black.opacity(0.38 * drawerProgress)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.easeOut(duration: 0.20)) {
                                showSnippets = false
                                drawerDragY = 0
                            }
                        }
                        .zIndex(29)
                        .transition(.opacity)

                    VStack {
                        Spacer()
                        SnippetsDrawerView(
                            eventId: ev.id,
                            dragTranslationY: $drawerDragY,
                            drawerHeight: drawerHeight,
                            onClose: {
                                withAnimation(.easeOut(duration: 0.20)) {
                                    showSnippets = false
                                    drawerDragY = 0
                                }
                            }
                        )
                        .offset(y: max(0, drawerDragY))
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .zIndex(30)
                    .transition(.move(edge: .bottom))
                }
            }
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { newSize in
                viewportSize = newSize
            }
            .sheet(item: $activeModal) { modal in
                editModalSheet(modal: modal, event: ev, palette: palette)
            }
            .fullScreenCover(isPresented: $showCropper) {
                if ev.backgroundType == .photo, let img = MediaStorage.loadImage(for: ev.backgroundValue) {
                    PhotoCropperView(
                        image: img,
                        previewTitle: ev.title,
                        previewSubtitle: "FRAMING PREVIEW",
                        fontKey: activeFont,
                        initialScale: ev.cropScale,
                        initialOffsetX: ev.cropOffsetX,
                        initialOffsetY: ev.cropOffsetY,
                        initialDimOpacity: ev.dimOpacity,
                        themeMode: store.settings.themeMode,
                        onCancel: { showCropper = false },
                        onConfirm: { scale, ox, oy, dim in
                            var copy = ev
                            copy.cropScale = scale
                            copy.cropOffsetX = ox
                            copy.cropOffsetY = oy
                            copy.dimOpacity = dim
                            store.updateEvent(copy)
                            HapticEngine.shared.playSuccess()
                            showCropper = false
                        }
                    )
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let shareImage {
                    ActivityShareSheet(activityItems: [shareImage])
                }
            }
            .confirmationDialog("Delete \"\(ev.title)\"?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete Countdown", role: .destructive) {
                    HapticEngine.shared.playRigidImpact()
                    store.deleteEvent(id: ev.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let fileName = try? MediaStorage.saveImageData(data) {
                        var copy = ev
                        copy.backgroundType = .photo
                        copy.backgroundValue = fileName
                        copy.photoAttribution = nil
                        copy.cropScale = 1.0
                        copy.cropOffsetX = 0.0
                        copy.cropOffsetY = 0.0
                        store.updateEvent(copy)
                        HapticEngine.shared.playSuccess()
                        activeModal = nil
                    }
                }
            }
        } else {
            ZStack {
                palette.background.ignoresSafeArea()
                VStack(spacing: 14) {
                    Text("Event not found")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(palette.text)
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func actionMenuCard(event: CountdownEvent, palette: UntilPalette) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                menuItem("Edit Title", icon: "pencil", palette: palette) {
                    draftTitle = event.title
                    activeModal = .title
                }
                menuDivider(palette)
                menuItem("Date & Repeat", icon: "calendar", palette: palette) {
                    draftDate = event.targetDate
                    draftAllDay = event.isAllDay
                    draftRepeat = event.repeatRule
                    activeModal = .date
                }
                menuDivider(palette)
                menuItem("Countdown Format", icon: "clock", palette: palette) {
                    activeModal = .format
                }
                menuDivider(palette)
                menuItem("Category", icon: "tag", palette: palette) {
                    activeModal = .category
                }
                menuDivider(palette)
                menuItem("Title Font", icon: "textformat", palette: palette) {
                    activeModal = .font
                }
                menuDivider(palette)
                menuItem("Change Background", icon: "photo", palette: palette) {
                    bgSearchQuery = event.title
                    activeModal = .background
                    Task { await runBackgroundUnsplashSearch(query: event.title) }
                }
                if event.backgroundType == .photo {
                    menuDivider(palette)
                    menuItem("Crop & Scrim", icon: "crop", palette: palette) {
                        showActionMenu = false
                        showCropper = true
                    }
                }
                menuDivider(palette)
                menuItem("Reminders", icon: "bell", palette: palette) {
                    draftReminders = event.reminderOffsets
                    activeModal = .reminders
                }
                menuDivider(palette)
                menuItem(
                    event.isPinnedWidget ? "Unpin from Widget" : "Pin to Widget",
                    icon: event.isPinnedWidget ? "pin.slash" : "pin",
                    palette: palette
                ) {
                    showActionMenu = false
                    store.pinEventToWidget(event.isPinnedWidget ? nil : event.id)
                    HapticEngine.shared.playRigidImpact()
                }
                menuDivider(palette)
                menuItem(
                    event.hideFromWidgets ? "Show in Widgets" : "Hide from Widgets",
                    icon: event.hideFromWidgets ? "eye" : "eye.slash",
                    palette: palette
                ) {
                    showActionMenu = false
                    var copy = event
                    copy.hideFromWidgets.toggle()
                    store.updateEvent(copy)
                    HapticEngine.shared.playSelection()
                }
                menuDivider(palette)
                menuItem("Delete Event", icon: "trash", isDestructive: true, palette: palette) {
                    showActionMenu = false
                    showDeleteConfirm = true
                }
            }
            .padding(.vertical, 6)
        }
        .frame(width: min(viewportSize.width - 32, 282))
        .frame(maxHeight: viewportSize.height * 0.68)
        .untilGlass(
            in: RoundedRectangle(cornerRadius: 24, style: .continuous),
            themeMode: store.settings.themeMode
        )
        .shadow(color: .black.opacity(0.28), radius: 24, x: 0, y: 12)
    }

    @ViewBuilder
    private func menuItem(
        _ label: String,
        icon: String,
        isDestructive: Bool = false,
        palette: UntilPalette,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.12)) {
                showActionMenu = false
            }
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .frame(width: 24)
                Text(label)
                    .font(.system(size: 16.5, weight: .semibold))
                Spacer()
            }
            .foregroundStyle(isDestructive ? palette.danger : palette.text)
            .padding(.horizontal, 18)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(TactileButtonStyle(scaleTo: 0.98, haptic: .selection))
    }

    @ViewBuilder
    private func menuDivider(_ palette: UntilPalette) -> some View {
        Divider()
            .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func editModalSheet(modal: ActiveEditModal, event: CountdownEvent, palette: UntilPalette) -> some View {
        NavigationStack {
            Group {
                switch modal {
                case .title:
                    Form {
                        TextField("Event Title", text: $draftTitle)
                            .onChange(of: draftTitle) { _, val in
                                if val.count > 40 { draftTitle = String(val.prefix(40)) }
                            }
                    }
                    .navigationTitle("Edit Title")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                let clean = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !clean.isEmpty else { return }
                                var copy = event
                                copy.title = clean
                                store.updateEvent(copy)
                                HapticEngine.shared.playSuccess()
                                activeModal = nil
                            }
                        }
                    }

                case .date:
                    Form {
                        DatePicker("Date", selection: $draftDate, displayedComponents: draftAllDay ? [.date] : [.date, .hourAndMinute])
                            .datePickerStyle(.graphical)
                        Toggle("All Day", isOn: $draftAllDay)
                        Picker("Repeat", selection: $draftRepeat) {
                            ForEach(RepeatRule.allCases, id: \.self) { rule in
                                Text(rule.label).tag(rule)
                            }
                        }
                    }
                    .navigationTitle("Date & Repeat")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                var copy = event
                                copy.targetDate = draftAllDay ? Calendar.current.startOfDay(for: draftDate) : draftDate
                                copy.isAllDay = draftAllDay
                                copy.repeatRule = draftRepeat
                                store.updateEvent(copy)
                                HapticEngine.shared.playSuccess()
                                activeModal = nil
                            }
                        }
                    }

                case .format:
                    List {
                        Button("Use Global Default (\(store.settings.defaultFormat.label))") {
                            var copy = event
                            copy.countdownFormat = nil
                            store.updateEvent(copy)
                            activeModal = nil
                        }
                        ForEach(CountdownFormat.allCases, id: \.self) { fmt in
                            Button {
                                var copy = event
                                copy.countdownFormat = fmt
                                store.updateEvent(copy)
                                HapticEngine.shared.playSelection()
                                activeModal = nil
                            } label: {
                                HStack {
                                    Text(fmt.label).foregroundStyle(palette.text)
                                    Spacer()
                                    if event.countdownFormat == fmt {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Countdown Format")

                case .category:
                    List {
                        Button("None") {
                            var copy = event
                            copy.categoryId = nil
                            store.updateEvent(copy)
                            activeModal = nil
                        }
                        ForEach(store.categories) { cat in
                            Button {
                                var copy = event
                                copy.categoryId = cat.id
                                store.updateEvent(copy)
                                HapticEngine.shared.playSelection()
                                activeModal = nil
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: cat.sfSymbol)
                                        .foregroundStyle(Color(hex: cat.hexColor))
                                    Text(cat.name).foregroundStyle(palette.text)
                                    Spacer()
                                    if event.categoryId == cat.id {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Category")

                case .font:
                    List {
                        ForEach(EventFontKey.allCases, id: \.self) { key in
                            Button {
                                var copy = event
                                copy.fontKey = key
                                store.updateEvent(copy)
                                HapticEngine.shared.playSelection()
                                activeModal = nil
                            } label: {
                                HStack {
                                    Text(key.label)
                                        .font(key.font(size: 17, weight: .bold))
                                        .foregroundStyle(palette.text)
                                    Spacer()
                                    if (event.fontKey ?? store.settings.defaultFont) == key {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Title Font")

                case .reminders:
                    List {
                        ForEach([(0, "On day"), (1440, "1 day before"), (10080, "1 week before")], id: \.0) { offset, title in
                            let active = draftReminders.contains(offset)
                            Button {
                                if active {
                                    draftReminders.removeAll { $0 == offset }
                                } else {
                                    draftReminders.append(offset)
                                }
                                HapticEngine.shared.playSelection()
                            } label: {
                                HStack {
                                    Text(title).foregroundStyle(palette.text)
                                    Spacer()
                                    if active { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    }
                    .navigationTitle("Reminders")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                var copy = event
                                copy.reminderOffsets = draftReminders
                                store.updateEvent(copy)
                                HapticEngine.shared.playSuccess()
                                activeModal = nil
                            }
                        }
                    }

                case .background:
                    List {
                        Section("Photo Library") {
                            PhotosPicker(selection: $pickerItem, matching: .images) {
                                Label("Choose from Library", systemImage: "photo.on.rectangle")
                            }
                        }
                        Section("Unsplash Wallpapers") {
                            HStack(spacing: 8) {
                                TextField("Search Unsplash...", text: $bgSearchQuery)
                                    .submitLabel(.search)
                                    .onSubmit {
                                        Task { await runBackgroundUnsplashSearch(query: bgSearchQuery) }
                                    }
                                Button("Search") {
                                    Task { await runBackgroundUnsplashSearch(query: bgSearchQuery) }
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            }

                            if bgSearching || bgSavingPhoto {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            } else if !bgSearchResults.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(bgSearchResults) { item in
                                            Button {
                                                Task {
                                                    await applyUnsplashBackground(item, to: event)
                                                }
                                            } label: {
                                                AsyncImage(url: item.thumbURL) { phase in
                                                    switch phase {
                                                    case .success(let image):
                                                        image.resizable().scaledToFill()
                                                    default:
                                                        Color.secondary.opacity(0.2)
                                                    }
                                                }
                                                .frame(width: 92, height: 130)
                                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            }
                                            .buttonStyle(TactileButtonStyle(haptic: .selection))
                                        }
                                    }
                                    .padding(.vertical, 6)
                                }
                            }
                        }
                        Section("Gradients") {
                            ForEach(GradientPreset.presets) { preset in
                                Button {
                                    var copy = event
                                    copy.backgroundType = .gradient
                                    copy.backgroundValue = preset.serializedValue
                                    copy.photoAttribution = nil
                                    store.updateEvent(copy)
                                    HapticEngine.shared.playSelection()
                                    activeModal = nil
                                } label: {
                                    HStack(spacing: 12) {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(LinearGradient(colors: [Color(hex: preset.startHex), Color(hex: preset.endHex)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                            .frame(width: 34, height: 34)
                                        Text(preset.name).foregroundStyle(palette.text)
                                    }
                                }
                            }
                        }
                        Section("Solid Colours") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(SolidColorSwatches.all, id: \.self) { hex in
                                        Button {
                                            var copy = event
                                            copy.backgroundType = .solid
                                            copy.backgroundValue = hex
                                            copy.photoAttribution = nil
                                            store.updateEvent(copy)
                                            HapticEngine.shared.playSelection()
                                            activeModal = nil
                                        } label: {
                                            Circle()
                                                .fill(Color(hex: hex))
                                                .frame(width: 36, height: 36)
                                        }
                                    }
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }
                    .navigationTitle("Background")
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { activeModal = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func runBackgroundUnsplashSearch(query: String) async {
        bgSearching = true
        defer { bgSearching = false }
        if let hits = try? await PhotoSearchService.searchLiveWallpapers(rawQuery: query) {
            bgSearchResults = hits
        }
    }

    private func applyUnsplashBackground(_ item: PhotoSearchResult, to event: CountdownEvent) async {
        bgSavingPhoto = true
        defer { bgSavingPhoto = false }
        PhotoSearchService.trackUnsplashDownloadIfNeeded(item)
        if let fileName = try? await MediaStorage.downloadAndSaveRemoteImage(from: item.fullURL) {
            var copy = event
            copy.backgroundType = .photo
            copy.backgroundValue = fileName
            copy.photoAttribution = "\(item.author) • \(item.source)"
            copy.cropScale = 1.0
            copy.cropOffsetX = 0.0
            copy.cropOffsetY = 0.0
            store.updateEvent(copy)
            HapticEngine.shared.playSuccess()
            activeModal = nil
        }
    }

    private func renderShareCard(
        event: CountdownEvent,
        category: EventCategory?,
        display: CountdownDisplay,
        activeFont: EventFontKey
    ) {
        let renderer = ImageRenderer(
            content: ShareCardView(event: event, category: category, display: display, activeFont: activeFont)
        )
        renderer.scale = 3.0
        if let image = renderer.uiImage {
            shareImage = image
            showShareSheet = true
        }
    }
}
