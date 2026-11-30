import AppKit
import EventKit

/// Calendrier tel qu'affiché dans les réglages (groupé par compte).
struct CalendarInfo: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let color: RGBColor
    let accountID: String
    let accountTitle: String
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

    func calendars() -> [CalendarInfo] {
        guard access == .granted else { return [] }
        return store.calendars(for: .event).map { calendar in
            CalendarInfo(id: calendar.calendarIdentifier, title: calendar.title, color: Self.color(calendar.cgColor),
                         accountID: calendar.source?.sourceIdentifier ?? "", accountTitle: calendar.source?.title ?? "")
        }
        .sorted { ($0.accountTitle, $0.title) < ($1.accountTitle, $1.title) }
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
