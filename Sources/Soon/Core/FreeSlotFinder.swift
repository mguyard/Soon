import Foundation

/// Répartition des créneaux proposés.
enum SlotSpread: String, CaseIterable, Identifiable, Sendable {
    /// Les prochains créneaux, même à la suite.
    case none
    /// Au plus un par demi-journée (matin, après-midi).
    case halfDay
    /// Au plus un par jour.
    case day
    var id: String { rawValue }
}

/// Réglages de la recherche de créneaux (Réglages › Disponibilités).
struct SlotSearch: Equatable, Sendable {
    /// Durée du rendez-vous à placer.
    var duration: TimeInterval = 3600
    /// Marge libre gardée avant et après chaque évènement.
    var buffer: TimeInterval = 0
    /// Délai minimum avant le début d'un créneau proposé.
    var minimumNotice: TimeInterval = 3600
    var spread = SlotSpread.none
    var count = 3
}

/// Prochains créneaux disponibles : plages travaillées (jours, heures, pause déjeuner) moins les
/// évènements qui occupent le temps. Logique pure, testée.
enum FreeSlotFinder {
    /// Recherche sur deux semaines.
    static let searchDays = 14
    /// Les créneaux commencent sur la demi-heure, à partir du début de la plage travaillée.
    static let step: TimeInterval = 30 * 60

    /// Un évènement occupe-t-il le temps ? Non s'il est refusé, marqué « disponible » ou dans un
    /// calendrier décoché. Un évènement sur la journée entière (anniversaire, férié, télétravail)
    /// n'occupe la journée que s'il est marqué « absent ».
    static func blocksTime(_ meeting: Meeting, disabledCalendarIDs: Set<String>) -> Bool {
        guard !disabledCalendarIDs.contains(meeting.calendarID),
              meeting.participationStatus != .declined,
              meeting.availability != .free else { return false }
        return !meeting.isAllDay || meeting.availability == .unavailable
    }

    /// Intervalles occupés, triés et fusionnés.
    static func busyIntervals(_ meetings: [Meeting], disabledCalendarIDs: Set<String>) -> [DateInterval] {
        DaySummary.merged(meetings
            .filter { blocksTime($0, disabledCalendarIDs: disabledCalendarIDs) }
            .map { DateInterval(start: $0.start, end: max($0.start, $0.end)) })
    }

    static func next(busy: [DateInterval], now: Date, workingHours: WorkingHours, search: SlotSearch,
                     calendar: Calendar) -> [DateInterval] {
        guard search.duration > 0, search.count > 0 else { return [] }
        let blocked = DaySummary.merged(busy.map {
            DateInterval(start: $0.start.addingTimeInterval(-search.buffer), end: $0.end.addingTimeInterval(search.buffer))
        })
        let earliest = now.addingTimeInterval(max(0, search.minimumNotice))
        var slots: [DateInterval] = []
        var day = calendar.startOfDay(for: now)

        days: for _ in 0..<searchDays {
            defer { day = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400) }
            for window in workingHours.windows(on: day, calendar: calendar) {
                var start = window.start
                while start.addingTimeInterval(search.duration) <= window.end {
                    let slot = DateInterval(start: start, duration: search.duration)
                    if isFree(slot, earliest: earliest, blocked: blocked, taken: slots),
                       !sharesPeriod(slot, with: slots.last, spread: search.spread, workingHours: workingHours, calendar: calendar) {
                        slots.append(slot)
                        if slots.count == search.count { break days }
                    }
                    start = start.addingTimeInterval(step)
                }
            }
        }
        return slots
    }

    /// Demi-journée : le matin s'arrête au début de la pause déjeuner, ou à midi sans pause.
    static func isAfternoon(_ date: Date, workingHours: WorkingHours, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return minutes >= (workingHours.lunch?.lowerBound ?? 12 * 60)
    }

    /// Le créneau tombe-t-il dans le même jour (ou la même demi-journée) que le précédent ?
    /// Les créneaux sont trouvés dans l'ordre : comparer au dernier suffit.
    private static func sharesPeriod(_ slot: DateInterval, with previous: DateInterval?, spread: SlotSpread,
                                     workingHours: WorkingHours, calendar: Calendar) -> Bool {
        guard let previous, spread != .none, calendar.isDate(slot.start, inSameDayAs: previous.start) else { return false }
        guard spread == .halfDay else { return true }
        return isAfternoon(slot.start, workingHours: workingHours, calendar: calendar)
            == isAfternoon(previous.start, workingHours: workingHours, calendar: calendar)
    }

    private static func isFree(_ slot: DateInterval, earliest: Date, blocked: [DateInterval], taken: [DateInterval]) -> Bool {
        guard slot.start >= earliest else { return false }
        if let last = taken.last, slot.start < last.end { return false }
        return !blocked.contains { $0.start < slot.end && $0.end > slot.start }
    }
}

/// Textes des créneaux : « Demain   10:00–11:00 » dans le menu, « mardi 1 décembre, 10:00–11:00 »
/// une fois copiés (le destinataire ne sait pas quel jour on est « demain »).
enum FreeSlotFormatter {
    static func menuDay(_ date: Date, now: Date, formatter: CountdownFormatter) -> String {
        let calendar = formatter.calendar
        if calendar.isDate(date, inSameDayAs: now) { return formatter.localize("Today") }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return formatter.localize("Tomorrow")
        }
        return date.formatted(style(formatter).weekday(.abbreviated).day().month(.abbreviated))
    }

    static func fullDay(_ date: Date, formatter: CountdownFormatter) -> String {
        date.formatted(style(formatter).weekday(.wide).day().month(.wide))
    }

    /// Une ligne par créneau, prête à coller dans un e-mail.
    static func copyText(_ slots: [DateInterval], formatter: CountdownFormatter) -> String {
        slots.map { "• " + fullDay($0.start, formatter: formatter) + ", " + formatter.range($0.start, $0.end) }
            .joined(separator: "\n")
    }

    private static func style(_ formatter: CountdownFormatter) -> Date.FormatStyle {
        var style = Date.FormatStyle(date: .omitted, time: .omitted, locale: formatter.locale,
                                     calendar: formatter.calendar, timeZone: formatter.timeZone)
        style.capitalizationContext = .standalone
        return style
    }
}
