import Foundation

// Modèle de réunion, détaché d'EventKit : CalendarService convertit chaque EKEvent en Meeting
// dès la lecture. Toute la logique de Core/ travaille sur ces valeurs, sans interface ni EventKit.

/// Couleur sRGB d'un calendrier (valeurs simples : comparables, transmissibles entre tâches).
struct RGBColor: Hashable, Sendable, Codable {
    let red: Double
    let green: Double
    let blue: Double

    static let gray = RGBColor(red: 0.56, green: 0.56, blue: 0.58)
}

/// Réponse de l'utilisateur à l'invitation.
enum ParticipationStatus: String, Sendable, Codable {
    case accepted, declined, tentative, pending, unknown
}

/// Disponibilité affichée pendant l'évènement (« Occupé », « Disponible »…).
enum Availability: String, Sendable, Codable {
    case busy, free, tentative, unavailable
}

struct Meeting: Identifiable, Hashable, Sendable {
    /// Identifiant de l'occurrence : identifiant de l'évènement + date de début
    /// (les occurrences d'une réunion récurrente partagent le même évènement).
    let id: String
    /// Identifiant EventKit de l'évènement, pour l'ouvrir dans Calendrier.
    let eventIdentifier: String?
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let calendarID: String
    let calendarTitle: String
    let calendarColor: RGBColor
    let participationStatus: ParticipationStatus
    /// Nombre de participants invités (0 : évènement personnel, bloc de travail).
    let attendeeCount: Int
    let availability: Availability
    let url: URL?
    let location: String?
    let notes: String?
    let lastModified: Date?
    /// Lien pour rejoindre : trouvé par MeetingLinkDetector, ou par Apple Intelligence.
    let link: MeetingLink?

    var hasAttendees: Bool { attendeeCount > 0 }
    var duration: TimeInterval { end.timeIntervalSince(start) }

    /// Durée à partir de laquelle un évènement avec des heures compte comme « sur la journée ».
    static let multiDayThreshold: TimeInterval = 24 * 3600

    /// Évènement sur la journée, ou de 24 h ou plus (congrès, voyage, absence saisie avec des
    /// heures) : affiché dans « Toute la journée », sans décompte, alerte ni Concentration.
    /// Les créneaux disponibles gardent les vraies heures (`isAllDay`).
    var showsAsAllDay: Bool { isAllDay || duration >= Self.multiDayThreshold }

    /// Copie avec un autre lien (résultat d'Apple Intelligence).
    func with(link: MeetingLink?) -> Meeting {
        Meeting(id: id, eventIdentifier: eventIdentifier, title: title, start: start, end: end,
                isAllDay: isAllDay, calendarID: calendarID, calendarTitle: calendarTitle,
                calendarColor: calendarColor, participationStatus: participationStatus,
                attendeeCount: attendeeCount, availability: availability, url: url,
                location: location, notes: notes, lastModified: lastModified, link: link)
    }

    /// La réunion est-elle en cours à cet instant ?
    func isInProgress(at now: Date) -> Bool { start <= now && now < end }

    /// Titre affiché : jamais vide.
    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? L10n.t("Untitled meeting") : trimmed
    }
}
