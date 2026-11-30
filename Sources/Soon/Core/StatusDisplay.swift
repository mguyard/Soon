import Foundation

/// Mode d'affichage de la barre des menus (Réglages › Barre des menus).
enum DisplayMode: String, CaseIterable, Identifiable, Sendable {
    case countdown, countdownTitle, iconOnly, startTime
    var id: String { rawValue }
}

/// Variante de l'icône de la barre des menus.
enum StatusGlyph: Sendable, Equatable {
    /// Carte, titre et barre presque pleine : une réunion arrive.
    case upcoming
    /// Carte avec le titre seul : plus de réunion aujourd'hui, ou aucune dans la fenêtre d'anticipation.
    case empty
    /// Carte pleine : temps restant de la réunion en cours.
    case live
    /// Carte et point d'exclamation : accès à Calendrier manquant.
    case warning
}

struct StatusDisplaySettings: Equatable, Sendable {
    var mode: DisplayMode = .countdown
    var showIcon = true
    var showRemaining = false
    var titleLength = 20
    var lookahead: TimeInterval = 12 * 3600
}

/// Ce que montre l'élément de la barre des menus.
struct StatusDisplay: Equatable, Sendable {
    let glyph: StatusGlyph
    /// L'icône est masquée seulement si un texte la remplace (réglage « Afficher l'icône »).
    let showsGlyph: Bool
    let text: String?
    let tooltip: String
    let accessibilityLabel: String
}

/// Calcul de l'affichage. Logique pure, testée.
enum StatusDisplayBuilder {
    /// Situation affichée, par ordre de priorité.
    enum Situation: Equatable {
        case startingSoon(Meeting)      // commence dans 5 min ou moins
        case justStarted(Meeting)       // a commencé il y a moins de 5 min
        case remaining(Meeting)         // en cours, temps restant demandé
        case upcoming(Meeting)          // prochaine réunion du jour, dans la fenêtre d'anticipation
        case inProgress(Meeting)        // en cours, sans temps restant
        case idle                       // rien à venir
    }

    /// Le décompte ne montre que les réunions du jour : le soir, la réunion de demain matin
    /// n'apparaît qu'à minuit (sauf si elle commence dans 5 min).
    static func situation(meetings: [Meeting], now: Date, settings: StatusDisplaySettings,
                          calendar: Calendar = .current) -> Situation {
        let next = Scheduler.next(in: meetings, at: now)
        let current = Scheduler.current(in: meetings, at: now)
        if let next, next.start.timeIntervalSince(now) <= Scheduler.imminentWindow { return .startingSoon(next) }
        if let current, now.timeIntervalSince(current.start) < Scheduler.justStartedWindow { return .justStarted(current) }
        if let current, settings.showRemaining, settings.mode != .iconOnly { return .remaining(current) }
        if let next, next.start.timeIntervalSince(now) <= settings.lookahead, calendar.isDate(next.start, inSameDayAs: now) {
            return .upcoming(next)
        }
        if let current { return .inProgress(current) }
        return .idle
    }

    static func build(meetings: [Meeting], now: Date, settings: StatusDisplaySettings,
                      hasCalendarAccess: Bool, formatter: CountdownFormatter, summaryLine: String? = nil) -> StatusDisplay {
        guard hasCalendarAccess else {
            let message = formatter.localize("Calendar access needed")
            return StatusDisplay(glyph: .warning, showsGlyph: true, text: nil, tooltip: message, accessibilityLabel: message)
        }
        let situation = situation(meetings: meetings, now: now, settings: settings, calendar: formatter.calendar)
        let text = self.text(for: situation, now: now, settings: settings, formatter: formatter)
        let glyph: StatusGlyph
        switch situation {
        case .idle: glyph = .empty
        case .remaining: glyph = .live
        default: glyph = .upcoming
        }
        let textModes: Set<DisplayMode> = [.countdown, .countdownTitle, .startTime]
        let showsGlyph = text == nil || !textModes.contains(settings.mode) || settings.showIcon
        var tooltip = self.tooltip(for: situation, meetings: meetings, now: now, formatter: formatter)
        if let summaryLine, !summaryLine.isEmpty { tooltip += "\n" + summaryLine }
        return StatusDisplay(glyph: glyph, showsGlyph: showsGlyph, text: text, tooltip: tooltip,
                             accessibilityLabel: accessibilityLabel(for: situation, now: now, formatter: formatter))
    }

    // MARK: - Texte

    static func text(for situation: Situation, now: Date, settings: StatusDisplaySettings, formatter: CountdownFormatter) -> String? {
        guard settings.mode != .iconOnly else { return nil }
        switch situation {
        case .startingSoon(let meeting), .upcoming(let meeting):
            switch settings.mode {
            case .startTime:
                return formatter.time(meeting.start)
            case .countdownTitle:
                return withTitle(formatter.countdown(to: meeting.start, now: now), meeting, settings)
            default:
                return formatter.countdown(to: meeting.start, now: now)
            }
        case .justStarted(let meeting):
            let now = formatter.localize("now")
            return settings.mode == .countdownTitle ? withTitle(now, meeting, settings) : now
        case .remaining(let meeting):
            let remaining = formatter.remaining(until: meeting.end, now: now)
            return settings.mode == .countdownTitle ? withTitle(remaining, meeting, settings) : remaining
        case .inProgress, .idle:
            return nil
        }
    }

    private static func withTitle(_ prefix: String, _ meeting: Meeting, _ settings: StatusDisplaySettings) -> String {
        prefix + " · " + TextTruncation.truncate(meeting.displayTitle, maxCharacters: settings.titleLength)
    }

    // MARK: - Bulle d'aide et VoiceOver

    /// « Next: Comité sécurité at 14:30 (Teams) ». Seul endroit où le titre apparaît en mode discret.
    static func tooltip(for situation: Situation, meetings: [Meeting], now: Date, formatter: CountdownFormatter) -> String {
        func provider(_ meeting: Meeting) -> String {
            meeting.link.map { " (" + $0.displayName + ")" } ?? ""
        }
        switch situation {
        case .startingSoon(let meeting), .upcoming(let meeting):
            return formatter.format("Next: %@ at %@", meeting.displayTitle, formatter.time(meeting.start)) + provider(meeting)
        case .justStarted(let meeting), .remaining(let meeting), .inProgress(let meeting):
            var text = formatter.format("Now: %@ until %@", meeting.displayTitle, formatter.time(meeting.end)) + provider(meeting)
            if let next = Scheduler.next(in: meetings, at: now) {
                text += "\n" + formatter.format("Next: %@ at %@", next.displayTitle, formatter.time(next.start)) + provider(next)
            }
            return text
        case .idle:
            if let next = Scheduler.next(in: meetings, at: now) {
                return formatter.format("Next: %@ at %@", next.displayTitle, formatter.time(next.start)) + provider(next)
            }
            return formatter.localize("No more meetings today")
        }
    }

    /// Le titre est toujours lu : VoiceOver ne s'entend que de l'utilisateur.
    static func accessibilityLabel(for situation: Situation, now: Date, formatter: CountdownFormatter) -> String {
        switch situation {
        case .startingSoon(let meeting), .upcoming(let meeting):
            let interval = meeting.start.timeIntervalSince(now)
            if interval <= 0 { return formatter.format("Meeting starting now: %@", meeting.displayTitle) }
            let minutes = CountdownFormatter.minutesRoundedUp(interval)
            return formatter.format("Next meeting in %@: %@", formatter.spoken(minutes: minutes), meeting.displayTitle)
        case .justStarted(let meeting):
            return formatter.format("Meeting starting now: %@", meeting.displayTitle)
        case .remaining(let meeting), .inProgress(let meeting):
            let minutes = max(1, CountdownFormatter.minutesRoundedUp(meeting.end.timeIntervalSince(now)))
            return formatter.format("Meeting in progress, %@ left: %@", formatter.spoken(minutes: minutes), meeting.displayTitle)
        case .idle:
            return formatter.localize("No more meetings today")
        }
    }
}
