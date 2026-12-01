import Foundation
import Testing
@testable import Until

@Suite("Until Core Domain Tests")
nonisolated struct UntilCoreTests {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0) throws -> Date {
        let comps = DateComponents(
            calendar: utcCalendar,
            timeZone: utcCalendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second
        )
        return try #require(utcCalendar.date(from: comps))
    }

    @Test("All 6 countdown formats and count-up calculations work accurately")
    func countdownFormats() throws {
        let created = try makeDate(2026, 1, 1)
        let now = try makeDate(2026, 5, 1, 10, 0, 0)
        let target = try makeDate(2026, 6, 10, 10, 0, 0) // 40 days ahead

        var event = CountdownEvent(
            title: "Summer Launch",
            targetDate: target,
            isAllDay: true,
            backgroundValue: "#0F172A|#312E81",
            createdAt: created
        )

        let daysRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(daysRes.primaryLabel == "IN 40 DAYS")
        #expect(daysRes.shortValue == "40")
        #expect(!daysRes.isPast)

        event.countdownFormat = .weeksDays
        let weeksRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(weeksRes.primaryLabel == "IN 5W 5D")

        event.countdownFormat = .monthsDays
        let monthsRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(monthsRes.primaryLabel == "IN 1M 9D")

        event.countdownFormat = .yearsMonthsDays
        let ymdRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(ymdRes.primaryLabel == "IN 1M 9D")

        event.countdownFormat = .liveClock
        let clockRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(clockRes.primaryLabel.contains(":"))

        event.countdownFormat = .percentage
        let pctRes = CountdownEngine.display(for: event, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(pctRes.primaryLabel.contains("% ELAPSED"))

        // Past count-up check
        let pastTarget = try makeDate(2026, 4, 21)
        let pastEvent = CountdownEvent(
            title: "First Marathon",
            targetDate: pastTarget,
            isAllDay: true,
            backgroundValue: "#0A0A0D"
        )
        let pastRes = CountdownEngine.display(for: pastEvent, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(pastRes.isPast)
        #expect(pastRes.primaryLabel == "10 DAYS AGO")

        // Today check
        let todayEvent = CountdownEvent(
            title: "Launch Today",
            targetDate: try makeDate(2026, 5, 1),
            isAllDay: true,
            backgroundValue: "#0A0A0D"
        )
        let todayRes = CountdownEngine.display(for: todayEvent, now: now, globalFormat: .days, calendar: utcCalendar)
        #expect(todayRes.isToday)
        #expect(todayRes.primaryLabel == "TODAY")
    }

    @Test("Weekly, monthly end-of-month, and leap-year recurrence clamp properly")
    func recurrenceEdgeCases() throws {
        // Monthly clamp: Jan 31 -> Feb 28 (2026 is non-leap)
        let jan31 = try makeDate(2026, 1, 31)
        let feb10 = try makeDate(2026, 2, 10)
        let monthlyNext = CountdownEngine.effectiveTargetDate(
            target: jan31,
            repeatRule: .monthly,
            isAllDay: true,
            now: feb10,
            calendar: utcCalendar
        )
        #expect(utcCalendar.component(.month, from: monthlyNext) == 2)
        #expect(utcCalendar.component(.day, from: monthlyNext) == 28)

        // Yearly leap-day clamp: Feb 29, 2024 -> Feb 28, 2026
        let feb29 = try makeDate(2024, 2, 29)
        let jan1_2026 = try makeDate(2026, 1, 1)
        let yearlyNext = CountdownEngine.effectiveTargetDate(
            target: feb29,
            repeatRule: .yearly,
            isAllDay: true,
            now: jan1_2026,
            calendar: utcCalendar
        )
        #expect(utcCalendar.component(.year, from: yearlyNext) == 2026)
        #expect(utcCalendar.component(.month, from: yearlyNext) == 2)
        #expect(utcCalendar.component(.day, from: yearlyNext) == 28)

        // Weekly occurrence matching
        let wednesdayEvent = CountdownEvent(
            title: "Team Sync",
            targetDate: try makeDate(2026, 4, 1), // Wednesday
            repeatRule: .weekly,
            backgroundValue: "#0A0A0D"
        )
        #expect(CountdownEngine.eventOccurs(wednesdayEvent, onDay: try makeDate(2026, 4, 15), calendar: utcCalendar))
        #expect(!CountdownEngine.eventOccurs(wednesdayEvent, onDay: try makeDate(2026, 4, 16), calendar: utcCalendar))
    }

    @Test("AutoCategoryDetector classifies event titles accurately", arguments: [
        ("Tokyo Trip 2027", "Travel"),
        ("Mom's 50th Birthday", "Celebrations"),
        ("Coachella Festival", "Music & Events"),
        ("Final Thesis Deadline", "Work & Study"),
        ("Melbourne Marathon", "Health & Fitness"),
        ("Adoption Anniversary", "Celebrations"),
        ("Pottery Studio Opening", "Personal")
    ])
    func autoCategoryClassification(title: String, expectedCategory: String) throws {
        let detected = try #require(AutoCategoryDetector.detect(from: title))
        #expect(detected.name == expectedCategory)
    }

    @Test("AutoCategoryDetector returns nil for empty titles")
    func autoCategoryBlank() {
        #expect(AutoCategoryDetector.detect(from: "") == nil)
        #expect(AutoCategoryDetector.detect(from: "   \n") == nil)
    }

    @Test("AestheticPhotoQueryBuilder strips personal noise while preserving destination subjects")
    func aestheticPhotoQuery() {
        let empty = AestheticPhotoQueryBuilder.build(from: "   ")
        #expect(empty.wallhavenQuery == "minimalist landscape")

        let birthday = AestheticPhotoQueryBuilder.build(from: "Mom's 50th Birthday Party")
        #expect(birthday.stockQuery == "minimalist warm glowing bokeh lights aesthetic")
        #expect(!birthday.stockQuery.contains("mom"))

        let tokyo = AestheticPhotoQueryBuilder.build(from: "Tokyo Trip 2027")
        #expect(tokyo.stockQuery == "tokyo aesthetic")
        #expect(tokyo.wallhavenQuery == "tokyo minimal")

        let custom = AestheticPhotoQueryBuilder.build(from: "Sarah's 1st Pottery Studio")
        #expect(custom.wallhavenQuery == "sarah pottery studio minimal")
        #expect(custom.stockQuery == "sarah pottery studio aesthetic")
    }

    @Test("BackupBundle JSON round-trip and 7-day widget midnight timeline stay consistent")
    func backupAndWidgetTimeline() throws {
        let now = try makeDate(2026, 5, 1, 9, 0, 0)
        let cat = EventCategory(name: "Travel", hexColor: "#38BDF8", sfSymbol: "airplane")
        let ev = CountdownEvent(
            title: "Kyoto Autumn",
            targetDate: try makeDate(2026, 5, 20),
            categoryId: cat.id,
            backgroundType: .gradient,
            backgroundValue: GradientPreset.presets[0].serializedValue
        )
        let snippet = EventSnippet(
            eventId: ev.id,
            kind: .todo,
            title: "Packing",
            items: [TodoEntry(label: "Passport", isCompleted: true)]
        )
        let settings = AppSettings(hasOnboarded: true, themeMode: .dark, pinnedWidgetEventId: ev.id)
        let bundle = BackupBundle(events: [ev], snippets: [snippet], categories: [cat], settings: settings)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(bundle)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode(BackupBundle.self, from: data)

        #expect(restored.events.count == 1)
        #expect(restored.events[0].title == "Kyoto Autumn")
        #expect(restored.snippets[0].items.count == 1)
        #expect(restored.categories[0].name == "Travel")

        let timeline = CountdownEngine.buildMidnightTimeline(
            events: [ev],
            now: now,
            settings: settings,
            days: 7,
            calendar: utcCalendar
        )
        #expect(timeline.count == 7)
        #expect(timeline[0].snapshot.title == "Kyoto Autumn")
        #expect(timeline[0].snapshot.shortValue == "19")
        #expect(timeline[1].snapshot.shortValue == "18")
    }
}
