import Foundation
@testable import Soon

// Outils communs des tests : dates fixes (fuseau de Paris, pour tester le changement d'heure),
// réunions fictives et table française lue directement dans le dépôt.

enum Fixture {
    static let timeZone = TimeZone(identifier: "Europe/Paris")!

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "fr_FR")
        return calendar
    }()

    /// « 2026-12-01 10:00 » (heure de Paris) ; accepte aussi les secondes (« 10:00:30 »).
    static func date(_ text: String) -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = text.count > 16 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd HH:mm"
        guard let date = formatter.date(from: text) else { fatalError("Date de test invalide : \(text)") }
        return date
    }

    static let zoomLink = MeetingLink(provider: .zoom, webURL: URL(string: "https://example.zoom.us/j/81234567890")!, source: .notes)
    static let teamsLink = MeetingLink(provider: .teams, webURL: URL(string: "https://teams.microsoft.com/l/meetup-join/19%3ameeting_x%40thread.v2/0")!, source: .notes)

    static func meeting(_ title: String, _ start: String, _ end: String, calendar: String = "work",
                        status: ParticipationStatus = .accepted, attendees: Int = 3,
                        availability: Availability = .busy, allDay: Bool = false,
                        link: MeetingLink? = zoomLink, notes: String? = nil) -> Meeting {
        let startDate = date(start)
        return Meeting(id: "\(title)|\(startDate.timeIntervalSince1970)", eventIdentifier: "event-\(title)",
                       title: title, start: startDate, end: date(end), isAllDay: allDay,
                       calendarID: calendar, calendarTitle: calendar.capitalized, calendarColor: .gray,
                       participationStatus: status, attendeeCount: attendees, availability: availability,
                       url: nil, location: nil, notes: notes, lastModified: nil, link: link)
    }

    /// Traductions françaises de l'app (Packaging/Localization/fr.lproj/Localizable.strings).
    static let french: [String: String] = {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Packaging/Localization/fr.lproj/Localizable.strings")
        return (NSDictionary(contentsOf: url) as? [String: String]) ?? [:]
    }()

    static func formatter(_ language: String) -> CountdownFormatter {
        if language == "fr" {
            let table = french
            return CountdownFormatter(localize: { table[$0] ?? $0 }, locale: Locale(identifier: "fr_FR"), timeZone: timeZone)
        }
        return CountdownFormatter(localize: { $0 }, locale: Locale(identifier: language), timeZone: timeZone)
    }
}

extension String {
    /// Remplace les espaces insécables par des espaces simples (comparaisons lisibles).
    var plainSpaces: String { replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ") }
}
