import Foundation

nonisolated public enum CountdownEngine {
    public static func startOfLocalDay(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    public static func clampedDate(
        year: Int,
        month: Int,
        desiredDay: Int,
        hour: Int,
        minute: Int,
        second: Int,
        calendar: Calendar = .current
    ) -> Date {
        var firstOfMonth = DateComponents(year: year, month: month, day: 1, hour: hour, minute: minute, second: second)
        firstOfMonth.calendar = calendar
        let baseMonthDate = calendar.date(from: firstOfMonth) ?? .now
        let maxDay = calendar.range(of: .day, in: .month, for: baseMonthDate)?.count ?? 28
        let safeDay = min(max(1, desiredDay), maxDay)
        var components = DateComponents(
            year: year,
            month: month,
            day: safeDay,
            hour: hour,
            minute: minute,
            second: second
        )
        components.calendar = calendar
        return calendar.date(from: components) ?? baseMonthDate
    }

    public static func effectiveTargetDate(
        target: Date,
        repeatRule: RepeatRule,
        isAllDay: Bool,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Date {
        guard repeatRule != .none else {
            return target
        }

        let referencePoint = isAllDay ? startOfLocalDay(now, calendar: calendar) : now
        let targetComps = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: target)
        let desiredHour = targetComps.hour ?? 0
        let desiredMinute = targetComps.minute ?? 0
        let desiredSecond = targetComps.second ?? 0

        if isAllDay {
            let baseStart = startOfLocalDay(target, calendar: calendar)
            if baseStart >= referencePoint {
                return target
            }
        } else if target >= referencePoint {
            return target
        }

        var candidate = target
        let desiredDay = targetComps.day ?? 1
        let desiredMonth = targetComps.month ?? 1

        switch repeatRule {
        case .none:
            return target

        case .weekly:
            let stepDays = 7
            let safetyLimit = 5200
            var iterations = 0
            while candidate < referencePoint && iterations < safetyLimit {
                candidate = calendar.date(byAdding: .day, value: stepDays, to: candidate) ?? candidate.addingTimeInterval(TimeInterval(stepDays * 86_400))
                iterations += 1
            }
            return candidate

        case .monthly:
            var year = targetComps.year ?? calendar.component(.year, from: target)
            var month = targetComps.month ?? calendar.component(.month, from: target)
            var iterations = 0
            while candidate < referencePoint && iterations < 1200 {
                month += 1
                if month > 12 {
                    month = 1
                    year += 1
                }
                candidate = clampedDate(
                    year: year,
                    month: month,
                    desiredDay: desiredDay,
                    hour: desiredHour,
                    minute: desiredMinute,
                    second: desiredSecond,
                    calendar: calendar
                )
                iterations += 1
            }
            return candidate

        case .yearly:
            var year = targetComps.year ?? calendar.component(.year, from: target)
            var iterations = 0
            while candidate < referencePoint && iterations < 200 {
                year += 1
                candidate = clampedDate(
                    year: year,
                    month: desiredMonth,
                    desiredDay: desiredDay,
                    hour: desiredHour,
                    minute: desiredMinute,
                    second: desiredSecond,
                    calendar: calendar
                )
                iterations += 1
            }
            return candidate
        }
    }

    public static func formatTargetDate(_ date: Date, isAllDay: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .medium
        formatter.timeStyle = isAllDay ? .none : .short
        return formatter.string(from: date)
    }

    public static func display(
        for event: CountdownEvent,
        now: Date = .now,
        globalFormat: CountdownFormat,
        calendar: Calendar = .current
    ) -> CountdownDisplay {
        let format = event.countdownFormat ?? globalFormat
        let effective = effectiveTargetDate(
            target: event.targetDate,
            repeatRule: event.repeatRule,
            isAllDay: event.isAllDay,
            now: now,
            calendar: calendar
        )

        let todayStart = startOfLocalDay(now, calendar: calendar)
        let targetStart = startOfLocalDay(effective, calendar: calendar)
        let daysDelta = calendar.dateComponents([.day], from: todayStart, to: targetStart).day ?? 0

        let isPast: Bool
        if event.isAllDay {
            isPast = daysDelta < 0
        } else {
            isPast = effective < now && daysDelta <= 0
        }

        let isToday = daysDelta == 0 && (!isPast || event.isAllDay)
        let absDays = abs(daysDelta)

        // Progress ratio between createdAt and effectiveTarget
        let totalSpan = max(1.0, effective.timeIntervalSince(event.createdAt))
        let elapsedSpan = max(0.0, now.timeIntervalSince(event.createdAt))
        let progressRatio = isPast ? 1.0 : min(1.0, max(0.0, elapsedSpan / totalSpan))

        let formattedDate = formatTargetDate(effective, isAllDay: event.isAllDay)

        if isToday && format != .liveClock {
            return CountdownDisplay(
                primaryLabel: "TODAY",
                shortValue: "0",
                unitLabel: "TODAY",
                isToday: true,
                isPast: false,
                daysDelta: 0,
                effectiveTarget: effective,
                formattedTargetDate: formattedDate,
                progressRatio: progressRatio
            )
        }

        let primaryLabel: String
        let shortValue: String
        let unitLabel: String

        switch format {
        case .days:
            if absDays == 1 {
                primaryLabel = isPast ? "1 DAY AGO" : "IN 1 DAY"
            } else {
                primaryLabel = isPast ? "\(absDays) DAYS AGO" : "IN \(absDays) DAYS"
            }
            shortValue = "\(absDays)"
            unitLabel = absDays == 1 ? (isPast ? "DAY AGO" : "DAY LEFT") : (isPast ? "DAYS AGO" : "DAYS LEFT")

        case .weeksDays:
            let weeks = absDays / 7
            let remDays = absDays % 7
            if weeks > 0 {
                let text = remDays > 0 ? "\(weeks)W \(remDays)D" : "\(weeks)W"
                primaryLabel = isPast ? "\(text) AGO" : "IN \(text)"
                shortValue = "\(weeks)W"
                unitLabel = remDays > 0 ? "\(remDays)D" : (weeks == 1 ? "WEEK" : "WEEKS")
            } else {
                primaryLabel = isPast ? "\(absDays)D AGO" : "IN \(absDays)D"
                shortValue = "\(absDays)"
                unitLabel = absDays == 1 ? "DAY" : "DAYS"
            }

        case .monthsDays:
            let earlier = min(todayStart, targetStart)
            let later = max(todayStart, targetStart)
            let comps = calendar.dateComponents([.month, .day], from: earlier, to: later)
            let m = comps.month ?? 0
            let d = comps.day ?? 0
            if m > 0 {
                let text = d > 0 ? "\(m)M \(d)D" : "\(m)M"
                primaryLabel = isPast ? "\(text) AGO" : "IN \(text)"
                shortValue = "\(m)M"
                unitLabel = d > 0 ? "\(d)D" : (m == 1 ? "MONTH" : "MONTHS")
            } else {
                primaryLabel = isPast ? "\(d)D AGO" : "IN \(d)D"
                shortValue = "\(d)"
                unitLabel = d == 1 ? "DAY" : "DAYS"
            }

        case .yearsMonthsDays:
            let earlier = min(todayStart, targetStart)
            let later = max(todayStart, targetStart)
            let comps = calendar.dateComponents([.year, .month, .day], from: earlier, to: later)
            let y = comps.year ?? 0
            let m = comps.month ?? 0
            let d = comps.day ?? 0
            var parts: [String] = []
            if y > 0 { parts.append("\(y)Y") }
            if m > 0 { parts.append("\(m)M") }
            if d > 0 || parts.isEmpty { parts.append("\(d)D") }
            let joined = parts.joined(separator: " ")
            primaryLabel = isPast ? "\(joined) AGO" : "IN \(joined)"
            shortValue = parts.first ?? "0D"
            unitLabel = isPast ? "AGO" : "LEFT"

        case .liveClock:
            let anchor = event.isAllDay ? targetStart : effective
            let diffSeconds = Int(abs(anchor.timeIntervalSince(now)))
            let d = diffSeconds / 86_400
            let h = (diffSeconds % 86_400) / 3_600
            let m = (diffSeconds % 3_600) / 60
            let s = diffSeconds % 60
            let formattedClock = String(format: "%d:%02d:%02d:%02d", d, h, m, s)
            primaryLabel = isPast ? "\(formattedClock) AGO" : formattedClock
            shortValue = "\(d)"
            unitLabel = isPast ? "D AGO" : "DAYS"

        case .percentage:
            let pct = Int((progressRatio * 100.0).rounded())
            primaryLabel = isPast ? "100% COMPLETE" : "\(pct)% ELAPSED"
            shortValue = "\(pct)%"
            unitLabel = "ELAPSED"
        }

        return CountdownDisplay(
            primaryLabel: primaryLabel,
            shortValue: shortValue,
            unitLabel: unitLabel,
            isToday: isToday,
            isPast: isPast,
            daysDelta: daysDelta,
            effectiveTarget: effective,
            formattedTargetDate: formattedDate,
            progressRatio: progressRatio
        )
    }

    public static func eventOccurs(
        _ event: CountdownEvent,
        onDay dayStart: Date,
        calendar: Calendar = .current
    ) -> Bool {
        let day = startOfLocalDay(dayStart, calendar: calendar)
        let base = startOfLocalDay(event.targetDate, calendar: calendar)

        switch event.repeatRule {
        case .none:
            return base == day
        case .weekly:
            guard day >= base else { return false }
            return calendar.component(.weekday, from: base) == calendar.component(.weekday, from: day)
        case .monthly:
            guard day >= base else { return false }
            let baseDay = calendar.component(.day, from: base)
            let daysInMonth = calendar.range(of: .day, in: .month, for: day)?.count ?? 28
            return calendar.component(.day, from: day) == min(baseDay, daysInMonth)
        case .yearly:
            guard day >= base else { return false }
            let baseMonth = calendar.component(.month, from: base)
            let dayMonth = calendar.component(.month, from: day)
            guard baseMonth == dayMonth else { return false }
            let baseDay = calendar.component(.day, from: base)
            let daysInMonth = calendar.range(of: .day, in: .month, for: day)?.count ?? 28
            return calendar.component(.day, from: day) == min(baseDay, daysInMonth)
        }
    }

    public static func buildWidgetSnapshot(
        events: [CountdownEvent],
        now: Date = .now,
        settings: AppSettings,
        calendar: Calendar = .current
    ) -> WidgetSnapshot {
        let eligible = events.filter { !$0.hideFromWidgets }
        guard !eligible.isEmpty else {
            var empty = WidgetSnapshot.empty
            empty.style = settings.widgetStyle
            return empty
        }

        let upcomingSorted = eligible
            .map { ev -> (CountdownEvent, CountdownDisplay) in
                (ev, display(for: ev, now: now, globalFormat: settings.defaultFormat, calendar: calendar))
            }
            .sorted { a, b in
                if a.1.isPast != b.1.isPast {
                    return !a.1.isPast
                }
                return abs(a.1.daysDelta) < abs(b.1.daysDelta)
            }

        let featuredPair: (CountdownEvent, CountdownDisplay)
        if let pinnedId = settings.pinnedWidgetEventId,
           let pinned = upcomingSorted.first(where: { $0.0.id == pinnedId }) {
            featuredPair = pinned
        } else if let explicitlyPinned = upcomingSorted.first(where: { $0.0.isPinnedWidget }) {
            featuredPair = explicitlyPinned
        } else {
            featuredPair = upcomingSorted[0]
        }

        let (featured, featuredDisplay) = featuredPair
        let secondary = upcomingSorted
            .filter { $0.0.id != featured.id }
            .prefix(4)
            .map { pair in
                WidgetSecondaryEntry(
                    id: pair.0.id,
                    title: pair.0.title,
                    countdownLabel: pair.1.primaryLabel,
                    shortValue: pair.1.shortValue
                )
            }

        let accentPair: (String, String)
        switch featured.backgroundType {
        case .gradient:
            accentPair = GradientPreset.parseColors(from: featured.backgroundValue)
        case .solid:
            accentPair = (featured.backgroundValue, featured.backgroundValue)
        case .photo:
            accentPair = ("#0F172A", "#1E293B")
        }

        return WidgetSnapshot(
            isEmpty: false,
            eventId: featured.id,
            title: featured.title,
            countdownLabel: featuredDisplay.primaryLabel,
            shortValue: featuredDisplay.shortValue,
            unitLabel: featuredDisplay.unitLabel,
            dateLabel: featuredDisplay.formattedTargetDate,
            style: settings.widgetStyle,
            accentStartHex: accentPair.0,
            accentEndHex: accentPair.1,
            deepLinkURLString: "\(AppConstants.urlScheme)://event/\(featured.id)",
            secondaryEvents: secondary
        )
    }

    public static func buildMidnightTimeline(
        events: [CountdownEvent],
        now: Date = .now,
        settings: AppSettings,
        days: Int = 7,
        calendar: Calendar = .current
    ) -> [(date: Date, snapshot: WidgetSnapshot)] {
        var entries: [(date: Date, snapshot: WidgetSnapshot)] = []
        entries.append((now, buildWidgetSnapshot(events: events, now: now, settings: settings, calendar: calendar)))

        let todayStart = startOfLocalDay(now, calendar: calendar)
        for offset in 1..<max(1, days) {
            if let midnight = calendar.date(byAdding: .day, value: offset, to: todayStart) {
                let snap = buildWidgetSnapshot(events: events, now: midnight, settings: settings, calendar: calendar)
                entries.append((midnight, snap))
            }
        }
        return entries
    }
}
