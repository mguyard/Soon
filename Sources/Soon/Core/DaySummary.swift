import Foundation

/// Heures de travail (Réglages › Disponibilités) : créneaux disponibles et plus grand créneau libre.
struct WorkingHours: Equatable, Sendable {
    /// Minutes depuis minuit.
    var startMinutes = 9 * 60
    var endMinutes = 18 * 60
    /// Jours travaillés, numérotés comme `Calendar` : 1 = dimanche … 7 = samedi.
    var workdays: Set<Int> = [2, 3, 4, 5, 6]
    /// Pause déjeuner en minutes depuis minuit ; nil sans pause.
    var lunch: Range<Int>?

    func isWorkday(_ date: Date, calendar: Calendar) -> Bool {
        workdays.contains(calendar.component(.weekday, from: date))
    }

    /// Plages travaillées d'un jour : heures de travail moins la pause déjeuner.
    /// Construites par le calendrier : justes aussi les jours de changement d'heure.
    func windows(on day: Date, calendar: Calendar) -> [DateInterval] {
        guard isWorkday(day, calendar: calendar) else { return [] }
        func at(_ minutes: Int) -> Date {
            let clamped = min(max(minutes, 0), 24 * 60 - 1)
            return calendar.date(bySettingHour: clamped / 60, minute: clamped % 60, second: 0, of: day)
                ?? calendar.startOfDay(for: day).addingTimeInterval(TimeInterval(clamped * 60))
        }
        let start = at(startMinutes)
        let end = at(endMinutes)
        guard start < end else { return [] }
        guard let lunch, lunch.lowerBound < lunch.upperBound else { return [DateInterval(start: start, end: end)] }
        let pauseStart = min(max(at(lunch.lowerBound), start), end)
        let pauseEnd = min(max(at(lunch.upperBound), start), end)
        return [DateInterval(start: start, end: pauseStart), DateInterval(start: pauseEnd, end: end)]
            .filter { $0.duration > 0 }
    }
}

/// Statistiques du jour, calculées par le code (jamais par le modèle). Logique pure, testée.
struct DaySummary: Equatable, Sendable {
    /// Suite de réunions séparées de 5 min au plus.
    struct Run: Equatable, Sendable {
        let start: Date
        let end: Date
        let count: Int
        var duration: TimeInterval { end.timeIntervalSince(start) }
    }

    let meetingCount: Int
    /// Temps passé en réunion : union des intervalles (deux réunions qui se chevauchent ne comptent qu'une fois).
    let busyTime: TimeInterval
    /// Plus longue suite, retenue si elle compte au moins 3 réunions ou dure au moins 2 h.
    let longestRun: Run?
    /// Plus grand créneau libre dans les heures de travail restantes (30 min au moins).
    let largestFreeSlot: DateInterval?

    static let runGap: TimeInterval = 5 * 60
    static let runMinimumCount = 3
    static let runMinimumDuration: TimeInterval = 2 * 3600
    static let freeSlotMinimum: TimeInterval = 30 * 60
    /// Le début du créneau libre est arrondi au quart d'heure suivant (« libre 14:45–16:00 ») :
    /// la phrase du résumé ne change pas à chaque minute.
    static let freeSlotRounding: TimeInterval = 15 * 60

    static func compute(meetings: [Meeting], day: Date, now: Date, workingHours: WorkingHours,
                        calendar: Calendar = .current) -> DaySummary {
        let bounds = Scheduler.dayBounds(of: day, calendar: calendar)
        let today = Scheduler.timed(meetings).filter { $0.start >= bounds.start && $0.start < bounds.end }
        let intervals = merged(today.map { DateInterval(start: max($0.start, bounds.start), end: min($0.end, bounds.end)) })
        let busy = intervals.reduce(0) { $0 + $1.duration }
        return DaySummary(meetingCount: today.count, busyTime: busy, longestRun: longestRun(today),
                          largestFreeSlot: freeSlot(busy: intervals, day: bounds.start, now: now,
                                                    workingHours: workingHours, calendar: calendar))
    }

    /// Union d'intervalles, triée.
    static func merged(_ intervals: [DateInterval]) -> [DateInterval] {
        var result: [DateInterval] = []
        for interval in intervals.sorted(by: { $0.start < $1.start }) {
            if let last = result.last, interval.start <= last.end {
                result[result.count - 1] = DateInterval(start: last.start, end: max(last.end, interval.end))
            } else {
                result.append(interval)
            }
        }
        return result
    }

    static func longestRun(_ meetings: [Meeting]) -> Run? {
        var best: Run?
        var current: Run?
        for meeting in meetings.sorted(by: { $0.start < $1.start }) {
            if let run = current, meeting.start.timeIntervalSince(run.end) <= runGap {
                current = Run(start: run.start, end: max(run.end, meeting.end), count: run.count + 1)
            } else {
                current = Run(start: meeting.start, end: meeting.end, count: 1)
            }
            if let candidate = current, qualifies(candidate), isLonger(candidate, than: best) { best = candidate }
        }
        return best
    }

    private static func qualifies(_ run: Run) -> Bool {
        run.count >= runMinimumCount || (run.count >= 2 && run.duration >= runMinimumDuration)
    }

    private static func isLonger(_ run: Run, than other: Run?) -> Bool {
        guard let other else { return true }
        return run.duration > other.duration || (run.duration == other.duration && run.count > other.count)
    }

    /// Plus grand créneau libre dans les plages travaillées, à partir de maintenant.
    static func freeSlot(busy: [DateInterval], day: Date, now: Date, workingHours: WorkingHours,
                         calendar: Calendar) -> DateInterval? {
        let from = roundedUp(now)
        var best: DateInterval?
        for window in workingHours.windows(on: day, calendar: calendar) where window.end > from {
            let remaining = DateInterval(start: max(window.start, from), end: window.end)
            for gap in gaps(in: remaining, busy: busy) { best = larger(gap, best) }
        }
        guard let best, best.duration >= freeSlotMinimum else { return nil }
        return best
    }

    /// Trous d'une plage entre des intervalles occupés triés et fusionnés (`merged`).
    static func gaps(in window: DateInterval, busy: [DateInterval]) -> [DateInterval] {
        var result: [DateInterval] = []
        var cursor = window.start
        for interval in busy where interval.end > cursor {
            if interval.start >= window.end { break }
            if interval.start > cursor { result.append(DateInterval(start: cursor, end: interval.start)) }
            cursor = max(cursor, interval.end)
        }
        if cursor < window.end { result.append(DateInterval(start: cursor, end: window.end)) }
        return result
    }

    private static func larger(_ slot: DateInterval, _ other: DateInterval?) -> DateInterval {
        guard let other else { return slot }
        return slot.duration > other.duration ? slot : other
    }

    private static func roundedUp(_ date: Date) -> Date {
        let seconds = date.timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (seconds / freeSlotRounding).rounded(.up) * freeSlotRounding)
    }
}

/// Phrase du résumé : « 6 meetings · 4 h 30 · 3 in a row 10:00–13:00 · free 15:00–16:00 ».
enum DaySummaryFormatter {
    static func text(_ summary: DaySummary, formatter: CountdownFormatter) -> String {
        guard summary.meetingCount > 0 else {
            var parts = [formatter.localize("No meetings today")]
            if let slot = summary.largestFreeSlot {
                parts.append(formatter.format("free %@", formatter.range(slot.start, slot.end)))
            }
            return parts.joined(separator: " · ")
        }
        var parts: [String] = []
        parts.append(summary.meetingCount == 1
                     ? formatter.localize("1 meeting")
                     : formatter.format("%lld meetings", Int64(summary.meetingCount)))
        parts.append(formatter.duration(minutes: Int((summary.busyTime / 60).rounded())))
        if let run = summary.longestRun {
            parts.append(formatter.format("%lld in a row %@", Int64(run.count), formatter.range(run.start, run.end)))
        }
        if let slot = summary.largestFreeSlot {
            parts.append(formatter.format("free %@", formatter.range(slot.start, slot.end)))
        }
        return parts.joined(separator: " · ")
    }
}
