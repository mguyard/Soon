import AppKit
import EventKit

/// Calendrier tel qu'affiché dans les réglages (groupé par compte).
struct CalendarInfo: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let color: RGBColor
    let accountID: String
    let accountTitle: String
    /// Rang du compte dans la liste : les vrais comptes (iCloud, Exchange, Google…) d'abord,
    /// puis Sur mon Mac, Calendriers abonnés et Autres.
    var accountRank = 0
}

/// Accès à Calendrier (EventKit). Seul endroit où apparaissent les types EventKit :
/// chaque évènement est converti en `Meeting` dès la lecture.
@MainActor
final class CalendarService {
    enum Access: Equatable {
        case granted, notDetermined, denied
    }

    private let store = EKEventStore()
    /// Appelé (regroupé) quand les calendriers ou les évènements changent.
    var onChange: (() -> Void)?
    private var pendingChange: Task<Void, Never>?

    init() {
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.scheduleChange() }
        }
    }

    var access: Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: return .granted
        case .notDetermined: return .notDetermined
        default: return .denied
        }
    }

    func requestAccess() async -> Bool {
        do {
            let granted = try await store.requestFullAccessToEvents()
            Log.calendar.info("Accès à Calendrier : \(granted)")
            if granted { store.reset() }
            return granted
        } catch {
            Log.calendar.error("Demande d'accès à Calendrier : \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    /// Plusieurs notifications arrivent souvent d'un coup (synchronisation Exchange) : on les regroupe.
    private func scheduleChange() {
        pendingChange?.cancel()
        pendingChange = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.onChange?()
        }
    }

    // MARK: - Calendriers

    /// Calendriers groupés par compte : les vrais comptes dans l'ordre alphabétique (sans tenir
    /// compte des majuscules, « iCloud » à sa place), puis Sur mon Mac, Calendriers abonnés et
    /// Autres ; les calendriers de chaque compte dans l'ordre alphabétique.
    func calendars() -> [CalendarInfo] {
        guard access == .granted else { return [] }
        return store.calendars(for: .event).map { calendar in
            CalendarInfo(id: calendar.calendarIdentifier, title: calendar.title, color: Self.color(calendar.cgColor),
                         accountID: calendar.source?.sourceIdentifier ?? "", accountTitle: Self.accountTitle(of: calendar.source),
                         accountRank: Self.accountRank(of: calendar.source))
        }
        .sorted { lhs, rhs in
            guard lhs.accountRank == rhs.accountRank else { return lhs.accountRank < rhs.accountRank }
            let account = lhs.accountTitle.localizedStandardCompare(rhs.accountTitle)
            guard account == .orderedSame else { return account == .orderedAscending }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }
    }

    /// Nom du compte affiché. EventKit donne des noms génériques en anglais (« Other »,
    /// « Subscribed Calendars », « On My Mac ») : ils sont traduits ; les autres (iCloud, le nom
    /// d'un compte Exchange ou Google) restent tels quels.
    static func accountRank(of source: EKSource?) -> Int {
        guard let source else { return 3 }
        switch source.sourceType {
        case .local: return 1
        case .subscribed: return 2
        case .birthdays: return 3
        default:
            switch source.title {
            case "", "Other": return 3
            case "Subscribed Calendars": return 2
            case "On My Mac": return 1
            default: return 0
            }
        }
    }

    static func accountTitle(of source: EKSource?) -> String {
        guard let source else { return L10n.t("Other") }
        switch source.sourceType {
        case .subscribed: return L10n.t("Subscribed Calendars")
        case .local: return L10n.t("On My Mac")
        case .birthdays: return L10n.t("Other")
        default: break
        }
        switch source.title {
        case "", "Other": return L10n.t("Other")
        case "Subscribed Calendars": return L10n.t("Subscribed Calendars")
        case "On My Mac": return L10n.t("On My Mac")
        default: return source.title
        }
    }

    // MARK: - Évènements

    /// Réunions entre deux dates, toutes (les filtres s'appliquent ensuite). Sans `detectLinks`
    /// (créneaux disponibles), les notes ne sont pas analysées.
    func meetings(from start: Date, to end: Date, detectLinks: Bool = true) -> [Meeting] {
        guard access == .granted, start < end else { return [] }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        // Évènements annulés (STATUS:CANCELLED) ignorés : ni décompte, ni alerte, ni Concentration.
        return store.events(matching: predicate).filter { $0.status != .canceled }
            .map { Self.meeting(from: $0, detectLinks: detectLinks) }
    }

    static func meeting(from event: EKEvent, detectLinks: Bool = true) -> Meeting {
        let start = event.startDate ?? Date.distantPast
        let notes = event.notes
        let location = event.location
        let url = event.url
        return Meeting(
            id: (event.calendarItemIdentifier) + "|" + String(Int(start.timeIntervalSince1970)),
            eventIdentifier: event.eventIdentifier,
            title: event.title ?? "",
            start: start,
            end: event.endDate ?? start,
            isAllDay: event.isAllDay,
            calendarID: event.calendar?.calendarIdentifier ?? "",
            calendarTitle: event.calendar?.title ?? "",
            calendarColor: color(event.calendar?.cgColor),
            participationStatus: participation(of: event),
            attendeeCount: event.attendees?.count ?? 0,
            availability: availability(of: event),
            url: url,
            location: location,
            notes: notes,
            lastModified: event.lastModifiedDate,
            link: detectLinks ? MeetingLinkDetector.detect(url: url, location: location, notes: notes) : nil
        )
    }

    private static func participation(of event: EKEvent) -> ParticipationStatus {
        guard let attendees = event.attendees, !attendees.isEmpty else { return .unknown }
        if let me = attendees.first(where: \.isCurrentUser) {
            switch me.participantStatus {
            case .accepted, .delegated, .completed, .inProcess: return .accepted
            case .declined: return .declined
            case .tentative: return .tentative
            case .pending: return .pending
            default: return .unknown
            }
        }
        // Organisateur : sa propre réunion.
        if event.organizer?.isCurrentUser == true { return .accepted }
        return .unknown
    }

    private static func availability(of event: EKEvent) -> Availability {
        switch event.availability {
        case .free: return .free
        case .tentative: return .tentative
        case .unavailable: return .unavailable
        default: return .busy
        }
    }

    private static func color(_ cgColor: CGColor?) -> RGBColor {
        guard let cgColor, let color = NSColor(cgColor: cgColor)?.usingColorSpace(.sRGB) else { return .gray }
        return RGBColor(red: Double(color.redComponent), green: Double(color.greenComponent), blue: Double(color.blueComponent))
    }
}
