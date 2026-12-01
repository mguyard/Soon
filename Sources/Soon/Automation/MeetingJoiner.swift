import AppKit

/// Navigateur installé, pour « Ouvrir les réunions web dans ».
struct BrowserInfo: Identifiable, Hashable {
    let id: String   // identifiant de l'app
    let name: String
}

/// Ouverture d'une réunion : app native si possible, sinon navigateur ; sans lien, l'évènement
/// s'ouvre dans Calendrier.
@MainActor
enum MeetingJoiner {
    static func join(_ meeting: Meeting, preferences: Preferences = .shared) {
        guard let link = meeting.link else {
            openInCalendar(meeting)
            return
        }
        if preferences.openInNativeApp, let native = NativeLinkRewriter.nativeURL(for: link),
           let app = NSWorkspace.shared.urlForApplication(toOpen: native) {
            if !NativeLinkRewriter.isInTrash(app) {
                Log.join.info("Ouverture dans l'app \(link.provider.rawValue, privacy: .public)")
                NSWorkspace.shared.open(native)
                return
            }
            Log.join.info("App \(link.provider.rawValue, privacy: .public) dans la Corbeille : lien web")
        }
        openWeb(link.webURL, browser: preferences.browserBundleID)
    }

    private static func openWeb(_ url: URL, browser: String) {
        if !browser.isEmpty, let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: browser) {
            Log.join.info("Ouverture dans le navigateur \(browser, privacy: .public)")
            NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(url)
        }
    }

    /// Ouvre l'évènement dans Calendrier ; à défaut, Calendrier seul.
    static func openInCalendar(_ meeting: Meeting) {
        if let identifier = meeting.eventIdentifier,
           let url = URL(string: "ical://ekevent/\(identifier)?method=show&options=more"),
           NSWorkspace.shared.open(url) {
            return
        }
        if let calendar = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
            NSWorkspace.shared.openApplication(at: calendar, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    /// Navigateurs qui savent ouvrir une adresse https.
    static func browsers() -> [BrowserInfo] {
        guard let probe = URL(string: "https://example.com") else { return [] }
        let apps = NSWorkspace.shared.urlsForApplications(toOpen: probe)
        var seen = Set<String>()
        return apps.compactMap { url -> BrowserInfo? in
            guard let bundle = Bundle(url: url), let id = bundle.bundleIdentifier, seen.insert(id).inserted else { return nil }
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            return BrowserInfo(id: id, name: name)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
