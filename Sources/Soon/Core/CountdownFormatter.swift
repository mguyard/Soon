import Foundation

/// Textes de durée et d'heure de Soon : « 12 min », « 1 h 05 », « maint. », « reste 18 min », « 14:30 ».
/// Les unités viennent des traductions (Localizable.strings) ; les heures suivent la langue et le
/// format 12/24 h du système. Logique pure, testée en anglais et en français.
struct CountdownFormatter: Sendable {
    /// Traduction d'une clé (L10n.t dans l'app, table chargée depuis le dépôt dans les tests).
    let localize: @Sendable (String) -> String
    let locale: Locale
    let timeZone: TimeZone

    init(localize: @escaping @Sendable (String) -> String = { L10n.t($0) },
         locale: Locale = .autoupdatingCurrent,
         timeZone: TimeZone = .autoupdatingCurrent) {
        self.localize = localize
        self.locale = locale
        self.timeZone = timeZone
    }

    /// Espace insécable : « 12 min » et « 1 h 05 » ne se coupent jamais (typographie française).
    static let nonBreakingSpace = "\u{00A0}"

    // MARK: - Durées

    /// Minutes entières, arrondies au-dessus : avec 30 s restantes, on affiche « 1 min », pas « 0 min ».
    static func minutesRoundedUp(_ interval: TimeInterval) -> Int {
        max(0, Int((interval / 60).rounded(.up)))
    }

    /// « 12 min », « 1 h 05 ».
    func duration(minutes: Int) -> String {
        let text: String
        if minutes < 60 {
            text = format("%lld min", Int64(minutes))
        } else {
            let hours = minutes / 60
            let rest = String(format: "%02d", minutes % 60)
            text = format("%lld h %@", Int64(hours), rest)
        }
        return text.replacingOccurrences(of: " ", with: Self.nonBreakingSpace)
    }

    /// Temps avant le début : « maint. » une fois l'heure atteinte, sinon « 12 min » ou « 1 h 05 ».
    func countdown(to start: Date, now: Date) -> String {
        let interval = start.timeIntervalSince(now)
        guard interval > 0 else { return localize("now") }
        return duration(minutes: Self.minutesRoundedUp(interval))
    }

    /// Temps restant d'une réunion en cours : « 18 min left » / « reste 18 min ».
    func remaining(until end: Date, now: Date) -> String {
        let minutes = max(1, Self.minutesRoundedUp(end.timeIntervalSince(now)))
        return format("%@ left", duration(minutes: minutes)).replacingOccurrences(of: " ", with: Self.nonBreakingSpace)
    }

    /// Durée lue par VoiceOver : « 12 minutes », « 1 heure et 5 minutes ».
    func spoken(minutes: Int) -> String {
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        formatter.allowedUnits = minutes >= 60 ? [.hour, .minute] : [.minute]
        return formatter.string(from: TimeInterval(max(minutes, 1) * 60)) ?? duration(minutes: minutes)
    }

    // MARK: - Heures

    /// Heure au format du système : « 14:30 », ou « 2:30 PM » selon la langue et les réglages.
    func time(_ date: Date) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: timeZone)
        style.capitalizationContext = .middleOfSentence
        return date.formatted(style)
    }

    /// « 14:30–15:00 ».
    func range(_ start: Date, _ end: Date) -> String {
        time(start) + "–" + time(end)
    }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        return calendar
    }

    // MARK: - Traductions

    func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: localize(key), locale: locale, arguments: args)
    }
}
