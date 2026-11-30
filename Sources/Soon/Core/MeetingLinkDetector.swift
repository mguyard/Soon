import Foundation

/// Service de visioconférence d'un lien.
enum MeetingProvider: String, CaseIterable, Sendable, Codable {
    case teams, zoom, meet, webex, slack, facetime, gotomeeting, whereby, jitsi, chime, other

    /// Nom affiché (noms de marque, sauf « Visio » pour un service inconnu).
    var displayName: String {
        switch self {
        case .teams: return "Teams"
        case .zoom: return "Zoom"
        case .meet: return "Google Meet"
        case .webex: return "Webex"
        case .slack: return "Slack"
        case .facetime: return "FaceTime"
        case .gotomeeting: return "GoTo Meeting"
        case .whereby: return "Whereby"
        case .jitsi: return "Jitsi"
        case .chime: return "Amazon Chime"
        case .other: return L10n.t("Video call")
        }
    }
}

/// Où le lien a été trouvé.
enum LinkSource: String, Sendable, Codable {
    case eventURL, location, notes, ai
}

/// Lien pour rejoindre une réunion. L'adresse de l'app native (zoommtg://, msteams:…) est
/// calculée au moment de rejoindre (NativeLinkRewriter), selon les apps installées.
struct MeetingLink: Hashable, Sendable {
    let provider: MeetingProvider
    let webURL: URL
    let source: LinkSource

    /// Nom affiché : le service, ou le site pour un service inconnu (lien trouvé par
    /// Apple Intelligence) — on voit toujours où mène le lien avant de le rejoindre.
    var displayName: String {
        guard provider == .other, let host = webURL.host else { return provider.displayName }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}

/// Recherche du lien d'une réunion dans l'URL, le lieu puis les notes de l'évènement.
/// Le premier lien de visioconférence l'emporte, dans cet ordre. Logique pure, testée
/// (Tests/SoonTests/InvitationCorpusTests.swift et son corpus d'invitations).
enum MeetingLinkDetector {
    static func detect(url: URL?, location: String?, notes: String?) -> MeetingLink? {
        if let url, let link = firstLink(in: url.absoluteString, source: .eventURL) { return link }
        if let location, let link = firstLink(in: location, source: .location) { return link }
        if let notes, let link = firstLink(in: notes, source: .notes) { return link }
        return nil
    }

    static func firstLink(in text: String, source: LinkSource) -> MeetingLink? {
        for candidate in candidates(in: text) {
            if let link = link(from: candidate, source: source) { return link }
        }
        return nil
    }

    /// Toutes les adresses du texte, désenveloppées : d'abord celles avec « https:// » dans leur
    /// ordre d'apparition, puis, en dernier recours, celles écrites sans (« zoom.us/j/123 »).
    static func candidates(in text: String) -> [String] {
        let normalized = InvitationText.normalized(text)
        let withScheme = matches(of: schemeURLPattern, in: normalized)
        let bare = matches(of: bareURLPattern, in: normalized)
            .filter { address in !withScheme.contains { $0.contains(address) } }
            .map { "https://" + $0 }
        return (withScheme + bare).map { LinkUnwrapper.unwrap(LinkUnwrapper.trimTrailingPunctuation($0)) }
    }

    /// Lien de visioconférence, ou `nil` si l'adresse n'en est pas un (aide, téléchargement…).
    static func link(from candidate: String, source: LinkSource) -> MeetingLink? {
        guard let url = URL(string: candidate), let provider = provider(for: url) else { return nil }
        return MeetingLink(provider: provider, webURL: url, source: source)
    }

    // MARK: - Services

    static func provider(for url: URL) -> MeetingProvider? {
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "zoommtg" { return .zoom }
        if scheme == "msteams" { return .teams }
        guard scheme == "https" || scheme == "http", let host = url.host?.lowercased() else { return nil }
        let path = url.path
        let lowerPath = path.lowercased()

        if isTeams(host: host, path: lowerPath) { return .teams }
        if isZoom(host: host, path: lowerPath) { return .zoom }
        if host == "meet.google.com", path.range(of: #"^/([a-z]{3}-[a-z]{4}-[a-z]{3})(/|$)"#, options: .regularExpression) != nil
            || (host == "meet.google.com" && lowerPath.hasPrefix("/lookup/")) {
            return .meet
        }
        if isWebex(host: host, path: lowerPath, query: url.query ?? "") { return .webex }
        if host == "app.slack.com", lowerPath.hasPrefix("/huddle/") { return .slack }
        if host == "facetime.apple.com", lowerPath.hasPrefix("/join") { return .facetime }
        if isGoTo(host: host, path: lowerPath) { return .gotomeeting }
        if host == "whereby.com" || host.hasSuffix(".whereby.com"), hasRoom(lowerPath, excluding: wherebyPages) { return .whereby }
        if host == "meet.jit.si", hasRoom(lowerPath, excluding: []) { return .jitsi }
        if host == "chime.aws", path.range(of: #"^/\d{6,}"#, options: .regularExpression) != nil { return .chime }
        if host == "app.chime.aws", lowerPath.hasPrefix("/meetings/") { return .chime }
        return nil
    }

    private static func isTeams(host: String, path: String) -> Bool {
        if path.hasPrefix("/meetingoptions") { return false }
        switch host {
        case "teams.microsoft.com", "gov.teams.microsoft.us", "dod.teams.microsoft.us", "teams.cloud.microsoft":
            return path.hasPrefix("/l/meetup-join/") || path.hasPrefix("/meet/")
        case "teams.live.com":
            return path.hasPrefix("/meet/")
        default:
            return false
        }
    }

    private static func isZoom(host: String, path: String) -> Bool {
        let zoomHost = host == "zoom.us" || host.hasSuffix(".zoom.us") || host == "zoomgov.com" || host.hasSuffix(".zoomgov.com")
        guard zoomHost else { return false }
        return path.range(of: #"^/(j|s|w|wc/join)/\d+"#, options: .regularExpression) != nil
            || path.range(of: #"^/my/[^/]+"#, options: .regularExpression) != nil
    }

    private static func isWebex(host: String, path: String, query: String) -> Bool {
        guard host.hasSuffix(".webex.com"), host != "help.webex.com", host != "www.webex.com" else { return false }
        if path.hasPrefix("/meet/") || path.hasPrefix("/join/") || path.hasPrefix("/wbxmjs/joinservice/") { return true }
        return path.hasSuffix("/j.php") && query.lowercased().contains("mtid=")
    }

    private static func isGoTo(host: String, path: String) -> Bool {
        switch host {
        case "meet.goto.com":
            return hasRoom(path, excluding: ["install", "download", "help"])
        case "global.gotomeeting.com", "app.gotomeeting.com":
            return path.hasPrefix("/join/")
        case "app.goto.com":
            return path.hasPrefix("/meeting/")
        default:
            return false
        }
    }

    private static let wherebyPages: Set<String> = ["information", "user", "org", "blog", "pricing", "login", "signup"]

    /// Le chemin désigne-t-il une salle (« /equipe-produit ») plutôt qu'une page du site ?
    private static func hasRoom(_ path: String, excluding pages: Set<String>) -> Bool {
        guard let first = path.split(separator: "/").first, !first.isEmpty else { return false }
        return !pages.contains(String(first))
    }

    // MARK: - Repérage des adresses

    private static let schemeURLPattern = #"(?:https?://|zoommtg://|msteams:/)[^\s<>"'`]+"#
    private static let bareURLPattern =
        #"\b(?:[a-z0-9-]+\.)*(?:zoom\.us|zoomgov\.com|meet\.google\.com|teams\.microsoft\.com|teams\.live\.com|webex\.com|meet\.jit\.si|whereby\.com|chime\.aws|meet\.goto\.com)/[^\s<>"'`]+"#

    private static func matches(of pattern: String, in text: String) -> [String] {
        guard let regex = InvitationText.compiled(pattern, options: [.caseInsensitive]) else { return [] }
        let source = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: source.length))
            .map { source.substring(with: $0.range) }
    }
}
