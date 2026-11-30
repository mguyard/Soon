import Foundation

/// Réglages de la Concentration automatique (Réglages › Concentration).
struct FocusSettings: Equatable, Sendable {
    var enabled = false
    var onlyWithVideoLink = true
}

/// Période pendant laquelle la Concentration reste activée : une réunion, ou une suite de
/// réunions qui s'enchaînent (moins de 2 min entre la fin de l'une et le début de la suivante).
struct FocusRun: Equatable, Sendable {
    let start: Date
    let end: Date

    func contains(_ date: Date) -> Bool { start <= date && date < end }
}

/// Logique pure, testée. La Concentration suit l'horaire, pas le fait d'avoir rejoint.
enum FocusPlanner {
    static let backToBackGap: TimeInterval = 2 * 60

    static func runs(_ meetings: [Meeting], settings: FocusSettings) -> [FocusRun] {
        guard settings.enabled else { return [] }
        let qualifying = Scheduler.timed(meetings).filter { !settings.onlyWithVideoLink || $0.link != nil }
        var runs: [FocusRun] = []
        for meeting in qualifying {
            if let last = runs.last, meeting.start.timeIntervalSince(last.end) <= backToBackGap {
                runs[runs.count - 1] = FocusRun(start: last.start, end: max(last.end, meeting.end))
            } else {
                runs.append(FocusRun(start: meeting.start, end: meeting.end))
            }
        }
        return runs
    }

    static func shouldBeActive(runs: [FocusRun], at now: Date) -> Bool {
        runs.contains { $0.contains(now) }
    }

    /// Prochain début ou fin de période.
    static func nextTransition(runs: [FocusRun], after now: Date) -> Date? {
        runs.flatMap { [$0.start, $0.end] }.filter { $0 > now }.min()
    }
}
