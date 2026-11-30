import Foundation

/// Filtres des évènements (Réglages › Calendriers). Ils s'appliquent partout : barre des menus,
/// agenda, alertes, Concentration, raccourci et résumé du jour.
struct FilterSettings: Equatable, Sendable {
    var disabledCalendarIDs: Set<String> = []
    var hideAllDay = true
    var hideDeclined = true
    var hidePending = false
    var hideTentative = false
    var hideFree = true
    var hideWithoutAttendees = false
    var hideWithoutVideoLink = false
    /// Mots exclus du titre, sans tenir compte de la casse ni des accents.
    var excludedKeywords: [String] = []

    /// « Lunch, Déjeuner, Focus » → ["Lunch", "Déjeuner", "Focus"].
    static func keywords(from text: String) -> [String] {
        text.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

/// Raison pour laquelle un évènement est masqué (diagnostic, captures).
enum FilterExclusion: String, Sendable {
    case disabledCalendar, allDay, declined, pending, tentative, free, withoutAttendees, withoutVideoLink, keyword
}

/// Logique pure, testée.
enum EventFilter {
    static func isIncluded(_ meeting: Meeting, settings: FilterSettings) -> Bool {
        exclusion(of: meeting, settings: settings) == nil
    }

    /// Premier filtre qui masque l'évènement, ou nil s'il est affiché.
    static func exclusion(of meeting: Meeting, settings: FilterSettings) -> FilterExclusion? {
        if settings.disabledCalendarIDs.contains(meeting.calendarID) { return .disabledCalendar }
        if settings.hideAllDay && meeting.showsAsAllDay { return .allDay }
        switch meeting.participationStatus {
        case .declined where settings.hideDeclined: return .declined
        case .pending where settings.hidePending: return .pending
        case .tentative where settings.hideTentative: return .tentative
        default: break
        }
        if settings.hideFree && meeting.availability == .free { return .free }
        if settings.hideWithoutAttendees && !meeting.hasAttendees { return .withoutAttendees }
        if settings.hideWithoutVideoLink && meeting.link == nil { return .withoutVideoLink }
        if matchesExcludedKeyword(meeting.title, keywords: settings.excludedKeywords) { return .keyword }
        return nil
    }

    static func apply(_ meetings: [Meeting], settings: FilterSettings) -> [Meeting] {
        meetings.filter { isIncluded($0, settings: settings) }
    }

    static func matchesExcludedKeyword(_ title: String, keywords: [String]) -> Bool {
        guard !keywords.isEmpty else { return false }
        let folded = fold(title)
        return keywords.contains { keyword in
            let key = fold(keyword)
            return !key.isEmpty && folded.contains(key)
        }
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }
}
