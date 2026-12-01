import SwiftUI

public struct HomeView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.colorScheme) private var colorScheme

    @Binding public var deepLinkedEventID: String?
    @Binding public var deepLinkedCreate: Bool

    @State private var activeTab: FeedTab = .upcoming
    @State private var selectedCategoryId: String?
    @State private var searchQuery = ""
    @State private var sortOrder: SortOrder = .soonest
    @State private var showFilterPopover = false

    @State private var showCreate = false
    @State private var showSettings = false
    @State private var showCalendar = false
    @State private var showCalendarImport = false
    @State private var selectedEventID: String?

    public init(deepLinkedEventID: Binding<String?>, deepLinkedCreate: Binding<Bool>) {
        self._deepLinkedEventID = deepLinkedEventID
        self._deepLinkedCreate = deepLinkedCreate
    }

    private var categoryById: [String: EventCategory] {
        Dictionary(uniqueKeysWithValues: store.categories.map { ($0.id, $0) })
    }

    private var filterTitle: String {
        if let selectedCategoryId, let cat = categoryById[selectedCategoryId] {
            return cat.name
        }
        return "All events"
    }

    private var filteredEvents: [CountdownEvent] {
        let now = Date.now
        let trimmedSearch = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let list = store.events.compactMap { ev -> (CountdownEvent, CountdownDisplay)? in
            if let selectedCategoryId, ev.categoryId != selectedCategoryId {
                return nil
            }
            if !trimmedSearch.isEmpty && !ev.title.lowercased().contains(trimmedSearch) {
                return nil
            }
            let display = CountdownEngine.display(for: ev, now: now, globalFormat: store.settings.defaultFormat)
            if activeTab == .upcoming && display.isPast {
                return nil
            }
            if activeTab == .previous && !display.isPast {
                return nil
            }
            return (ev, display)
        }

        let sorted: [(CountdownEvent, CountdownDisplay)]
        switch sortOrder {
        case .soonest:
            sorted = list.sorted { a, b in
                if activeTab == .upcoming {
                    return a.1.daysDelta < b.1.daysDelta
                } else {
                    return a.1.daysDelta > b.1.daysDelta
                }
            }
        case .title:
            sorted = list.sorted { $0.0.title.localizedCaseInsensitiveCompare($1.0.title) == .orderedAscending }
        case .newest:
            sorted = list.sorted { $0.0.createdAt > $1.0.createdAt }
        }
        return sorted.map(\.0)
    }

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)

        ZStack {
            palette.background.ignoresSafeArea()

            // Feed Content
            if filteredEvents.isEmpty {
                emptyState(palette: palette)
            } else {
                ScrollView(showsIndicators: false) {
                    feedContent
                        .padding(.horizontal, 16)
                        .padding(.top, 84)
                        .padding(.bottom, 108)
                }
            }

            // Top & Bottom Scroll Edge Soft Masks
            VStack {
                LinearGradient(
                    colors: [palette.background.opacity(0.95), palette.background.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 82)
                .allowsHitTesting(false)

                Spacer()

                LinearGradient(
                    colors: [palette.background.opacity(0.0), palette.background.opacity(0.95)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 92)
                .allowsHitTesting(false)
            }
            .ignoresSafeArea()

            // Floating Glass Header
            VStack {
                UntilGlassContainer(spacing: 12) {
                    HStack(spacing: 10) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "line.3.horizontal")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(palette.text)
                                .frame(width: 44, height: 44)
                                .untilGlass(in: Circle(), interactive: true, themeMode: store.settings.themeMode)
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))

                        Spacer()

                        Button {
                            let opening = !showFilterPopover
                            if opening {
                                HapticEngine.shared.playSoftImpact()
                            }
                            withAnimation(.spring(duration: 0.28, bounce: 0.0)) {
                                showFilterPopover.toggle()
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(filterTitle)
                                    .font(.system(size: 15, weight: .semibold))
                                    .lineLimit(1)
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 12, weight: .bold))
                                    .rotationEffect(.degrees(showFilterPopover ? 180 : 0))
                            }
                            .foregroundStyle(palette.text)
                            .padding(.horizontal, 18)
                            .frame(height: 44)
                            .untilGlass(in: Capsule(), interactive: true, themeMode: store.settings.themeMode)
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .none))

                        Spacer()

                        Button {
                            showCreate = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(palette.text)
                                .frame(width: 44, height: 44)
                                .untilGlass(in: Circle(), interactive: true, themeMode: store.settings.themeMode)
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                SegmentedPillView(selection: $activeTab, themeMode: store.settings.themeMode)
                    .padding(.bottom, 12)
            }

            // Origin-Anchored Filter Popover Overlay
            if showFilterPopover {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.16)) {
                            showFilterPopover = false
                        }
                    }
                    .transition(.opacity)

                VStack {
                    CategoryFilterPopover(
                        categories: store.categories,
                        selectedCategoryId: $selectedCategoryId,
                        searchQuery: $searchQuery,
                        sortOrder: $sortOrder,
                        themeMode: store.settings.themeMode,
                        onOpenCalendar: { showCalendar = true },
                        onDismiss: {
                            withAnimation(.easeOut(duration: 0.16)) {
                                showFilterPopover = false
                            }
                        }
                    )
                    .padding(.top, 60)
                    .padding(.horizontal, 16)
                    Spacer()
                }
                .transition(.scale(scale: 0.90, anchor: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showCreate) {
            CreateEventView()
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .sheet(isPresented: $showCalendar) {
            CalendarScreenView { eventId in
                showCalendar = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    selectedEventID = eventId
                }
            }
        }
        .sheet(isPresented: $showCalendarImport) {
            NavigationStack {
                CalendarImportView()
            }
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { selectedEventID != nil },
                set: { if !$0 { selectedEventID = nil } }
            )
        ) {
            if let selectedEventID {
                EventDetailView(eventID: selectedEventID)
            }
        }
        .onChange(of: deepLinkedEventID) { _, newValue in
            if let id = newValue {
                selectedEventID = id
                deepLinkedEventID = nil
            }
        }
        .onChange(of: deepLinkedCreate) { _, trigger in
            if trigger {
                showCreate = true
                deepLinkedCreate = false
            }
        }
    }

    @ViewBuilder
    private var feedContent: some View {
        let size = store.settings.eventCardSize
        if size == .grid {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(filteredEvents) { ev in
                    EventCardView(
                        event: ev,
                        category: ev.categoryId.flatMap { categoryById[$0] },
                        cardSize: .grid,
                        globalFormat: store.settings.defaultFormat,
                        globalFont: store.settings.defaultFont,
                        snippetCount: store.snippetCount(for: ev.id)
                    ) {
                        selectedEventID = ev.id
                    }
                }
            }
        } else {
            LazyVStack(spacing: 14) {
                ForEach(filteredEvents) { ev in
                    EventCardView(
                        event: ev,
                        category: ev.categoryId.flatMap { categoryById[$0] },
                        cardSize: size,
                        globalFormat: store.settings.defaultFormat,
                        globalFont: store.settings.defaultFont,
                        snippetCount: store.snippetCount(for: ev.id)
                    ) {
                        selectedEventID = ev.id
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func emptyState(palette: UntilPalette) -> some View {
        VStack(spacing: 16) {
            Image(systemName: activeTab == .upcoming ? "sparkles" : "clock.arrow.circlepath")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(palette.textMuted)

            Text(activeTab == .upcoming ? "No upcoming countdowns" : "No previous events")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(palette.text)

            Text(
                activeTab == .upcoming
                    ? "Create your first countdown or import an upcoming date from your iOS Calendar."
                    : "Completed and past events automatically appear here as count-up milestones."
            )
            .font(.system(size: 14.5))
            .foregroundStyle(palette.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 36)

            if activeTab == .upcoming {
                VStack(spacing: 10) {
                    Button {
                        showCreate = true
                    } label: {
                        Text("Create Countdown")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(palette.accentText)
                            .padding(.horizontal, 26)
                            .frame(height: 48)
                            .background(palette.accent, in: Capsule())
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .soft))

                    Button {
                        showCalendarImport = true
                    } label: {
                        Text("Import from Calendar")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(palette.text)
                            .padding(.horizontal, 20)
                            .frame(height: 44)
                            .background(palette.surfaceSubtle, in: Capsule())
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .soft))
                }
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
