import Foundation

/// Réunions en cours, à venir et « à rejoindre », et instants de rafraîchissement.
/// Travaille sur des réunions déjà filtrées. Logique pure, testée.
enum Scheduler {
    /// Une réunion qui commence dans ce délai passe avant la réunion en cours.
    static let imminentWindow: TimeInterval = 5 * 60
    /// Une réunion commencée depuis moins longtemps s'affiche « maint. ».
    static let justStartedWindow: TimeInterval = 5 * 60

    /// Réunions avec un horaire (sans les journées entières), triées par début.
    static func timed(_ meetings: [Meeting]) -> [Meeting] {
        meetings.filter { !$0.showsAsAllDay && $0.end > $0.start }.sorted { ($0.start, $0.end) < ($1.start, $1.end) }
    }

    /// Réunion en cours ; s'il y en a plusieurs, celle qui a commencé le plus récemment.
    static func current(in meetings: [Meeting], at now: Date) -> Meeting? {
        timed(meetings).filter { $0.isInProgress(at: now) }.max { $0.start < $1.start }
    }

    /// Prochaine réunion : la plus proche qui n'a pas encore commencé.
    static func next(in meetings: [Meeting], at now: Date) -> Meeting? {
        timed(meetings).first { $0.start > now }
    }

    /// Réunions qui commencent en même temps qu'une autre (alerte commune).
    static func startingTogether(with meeting: Meeting, in meetings: [Meeting]) -> [Meeting] {
        timed(meetings).filter { $0.start == meeting.start }
    }

    /// Réunion visée par le raccourci et le bouton « Rejoindre » : la prochaine si elle commence
    /// dans 5 min, sinon la réunion en cours si elle a un lien, sinon la prochaine.
    static func joinable(in meetings: [Meeting], at now: Date) -> Meeting? {
        let next = next(in: meetings, at: now)
        if let next, next.start.timeIntervalSince(now) <= imminentWindow { return next }
        if let current = current(in: meetings, at: now), current.link != nil { return current }
        return next
    }

    /// Prochaine minute pleine (affichage du décompte) ; celle d'après si la prochaine est à
    /// moins de 0,2 s (le minuteur se déclencherait aussitôt).
    static func nextMinuteBoundary(after now: Date, calendar: Calendar = .current) -> Date {
        let next = calendar.nextDate(after: now, matching: DateComponents(second: 0), matchingPolicy: .nextTime)
            ?? now.addingTimeInterval(60)
        return next.timeIntervalSince(now) < 0.2 ? next.addingTimeInterval(60) : next
    }

    /// Instants où l'affichage change d'état (pour des réunions qui ne commencent pas à la minute
    /// pleine) : 5 min avant, début, début + 5 min, fin.
    static func nextDisplayChange(in meetings: [Meeting], after now: Date) -> Date? {
        timed(meetings)
            .flatMap { [$0.start.addingTimeInterval(-imminentWindow), $0.start, $0.start.addingTimeInterval(justStartedWindow), $0.end] }
            .filter { $0 > now }
            .min()
    }

    /// Début du jour et début du lendemain.
    static func dayBounds(of date: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return (start, end)
    }
}
