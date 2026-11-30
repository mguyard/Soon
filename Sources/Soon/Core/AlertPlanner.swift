import Foundation

/// Réglages de l'alerte avant une réunion (Réglages › Alertes).
struct AlertSettings: Equatable, Sendable {
    var enabled = true
    /// Délai avant le début (0 à 10 min).
    var leadTime: TimeInterval = 60
    /// Calendriers sans alerte.
    var disabledCalendarIDs: Set<String> = []
    var onlyWithVideoLink = false
    /// Retrait automatique après le début (5 min par défaut) ; nil : jamais, l'alerte reste
    /// jusqu'à une réponse.
    var removalDelay: TimeInterval? = AlertPlanner.defaultRemovalDelay
}

/// Une alerte : une ou plusieurs réunions qui commencent en même temps.
struct AlertGroup: Equatable, Sendable {
    let start: Date
    let meetings: [Meeting]
    var meetingIDs: [String] { meetings.map(\.id) }
}

/// Mémoire des alertes : affichées (jamais deux fois) et reportées, en mémoire seulement.
/// Une occurrence est oubliée quand plus aucune alerte n'est possible pour elle (début + délai de
/// retrait) : la mémoire ne grossit pas, et une réunion à 23:58 ne revient pas à minuit.
struct AlertMemory: Equatable, Sendable {
    /// Identifiant de l'occurrence → son heure de début.
    private(set) var shown: [String: Date] = [:]
    private(set) var snoozedUntil: [String: Date] = [:]

    var shownIDs: Set<String> { Set(shown.keys) }

    func markingShown(_ group: AlertGroup) -> AlertMemory {
        var copy = self
        for meeting in group.meetings {
            copy.shown[meeting.id] = meeting.start
            copy.snoozedUntil[meeting.id] = nil
        }
        return copy
    }

    func snoozing(_ group: AlertGroup, until date: Date) -> AlertMemory {
        var copy = self
        for id in group.meetingIDs { copy.snoozedUntil[id] = date }
        return copy
    }

    /// Copie sans les occurrences pour lesquelles plus aucune alerte n'est possible : celles qui ont
    /// commencé depuis plus que `retention` (`AlertPlanner.retention(for:)`).
    func pruning(at now: Date, retention: TimeInterval = AlertPlanner.defaultRemovalDelay) -> AlertMemory {
        var copy = self
        let expired = shown.filter { $0.value.addingTimeInterval(retention) <= now }.map(\.key)
        for id in expired {
            copy.shown[id] = nil
            copy.snoozedUntil[id] = nil
        }
        return copy
    }
}

/// Moments des alertes. Logique pure, testée.
enum AlertPlanner {
    /// Retrait automatique par défaut : 5 min après le début.
    static let defaultRemovalDelay: TimeInterval = 5 * 60
    /// Sans retrait automatique (« Jamais »), la mémoire d'une occurrence est gardée une journée.
    static let neverRetention: TimeInterval = 24 * 3600
    static let snoozeChoices: [Int] = [1, 2, 5]

    /// Fin de la période d'alerte : début + délai de retrait, et toujours au plus tard la fin de la
    /// réunion (« Jamais » compris). Jusque-là, l'alerte reste due (réveil de veille, lancement
    /// tardif) et peut être reportée.
    static func deadline(start: Date, end: Date, settings: AlertSettings) -> Date {
        let end = max(start, end)
        guard let delay = settings.removalDelay else { return end }
        return min(start.addingTimeInterval(delay), end)
    }

    /// Retrait automatique d'une alerte : à la fin de la période d'alerte de la plus longue de ses réunions.
    static func removalDate(for group: AlertGroup, settings: AlertSettings) -> Date {
        deadline(start: group.start, end: group.meetings.map(\.end).max() ?? group.start, settings: settings)
    }

    /// Durée pendant laquelle une alerte montrée reste en mémoire.
    static func retention(for settings: AlertSettings) -> TimeInterval {
        settings.removalDelay ?? neverRetention
    }

    static func eligible(_ meetings: [Meeting], settings: AlertSettings) -> [Meeting] {
        guard settings.enabled else { return [] }
        return Scheduler.timed(meetings).filter { meeting in
            !settings.disabledCalendarIDs.contains(meeting.calendarID)
                && (!settings.onlyWithVideoLink || meeting.link != nil)
        }
    }

    static func alertTime(for meeting: Meeting, settings: AlertSettings) -> Date {
        meeting.start.addingTimeInterval(-settings.leadTime)
    }

    /// Réunion due : l'heure d'alerte est passée, la période d'alerte n'est pas finie,
    /// et l'alerte n'a pas déjà été montrée (ou son report est échu).
    static func isDue(_ meeting: Meeting, settings: AlertSettings, memory: AlertMemory, now: Date) -> Bool {
        guard now < deadline(start: meeting.start, end: meeting.end, settings: settings) else { return false }
        if let snooze = memory.snoozedUntil[meeting.id] { return snooze <= now }
        guard !memory.shownIDs.contains(meeting.id) else { return false }
        return alertTime(for: meeting, settings: settings) <= now
    }

    /// Alerte à montrer maintenant : la réunion due qui commence le plus tôt. Une carte par réunion,
    /// même pour des réunions simultanées (chacune son bouton Rejoindre, son report, sa croix) :
    /// appelée en boucle, elle les rend l'une après l'autre.
    static func dueGroup(meetings: [Meeting], settings: AlertSettings, memory: AlertMemory, now: Date) -> AlertGroup? {
        let due = eligible(meetings, settings: settings).filter { isDue($0, settings: settings, memory: memory, now: now) }
        guard let first = due.min(by: { $0.start < $1.start }) else { return nil }
        return AlertGroup(start: first.start, meetings: [first])
    }

    /// Prochain instant où une alerte deviendra due (minuteur ponctuel).
    static func nextFireDate(meetings: [Meeting], settings: AlertSettings, memory: AlertMemory, now: Date) -> Date? {
        var dates: [Date] = []
        for meeting in eligible(meetings, settings: settings)
        where now < deadline(start: meeting.start, end: meeting.end, settings: settings) {
            if let snooze = memory.snoozedUntil[meeting.id] {
                if snooze > now { dates.append(snooze) }
            } else if !memory.shownIDs.contains(meeting.id) {
                let time = alertTime(for: meeting, settings: settings)
                if time > now { dates.append(time) }
            }
        }
        return dates.min()
    }

    /// Heure de réapparition après un report, plafonnée à la fin de la période d'alerte ;
    /// `nil` si plus possible.
    static func snoozeDate(for group: AlertGroup, minutes: Int, now: Date, settings: AlertSettings = AlertSettings()) -> Date? {
        let end = group.meetings.map(\.end).max() ?? group.start
        let limit = deadline(start: group.start, end: end, settings: settings)
        let date = min(now.addingTimeInterval(TimeInterval(minutes * 60)), limit)
        return date > now ? date : nil
    }
}
