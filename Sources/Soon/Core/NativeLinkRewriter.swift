import Foundation

/// Adresse de l'app native correspondant à un lien web (Zoom, Teams, Webex). L'app appelante
/// ne l'utilise que si macOS connaît une app pour l'ouvrir. Logique pure, testée.
enum NativeLinkRewriter {
    static func nativeURL(for link: MeetingLink) -> URL? {
        let url = link.webURL
        let scheme = url.scheme?.lowercased()
        // Déjà une adresse d'app (zoommtg://, msteams:).
        if scheme == "zoommtg" || scheme == "msteams" { return url }
        switch link.provider {
        case .zoom: return zoom(url)
        case .teams: return teams(url)
        case .webex: return webex(url)
        default: return nil
        }
    }

    /// https://<hôte>/j/<id>?pwd=<p> → zoommtg://<hôte>/join?action=join&confno=<id>&pwd=<p>
    /// Les liens personnalisés (/my/…) restent web : Zoom les redirige lui-même vers l'app.
    private static func zoom(_ url: URL) -> URL? {
        guard let host = url.host else { return nil }
        let parts = url.path.split(separator: "/")
        guard parts.count >= 2, parts[0] == "j", parts[1].allSatisfy(\.isNumber) else { return nil }
        var components = URLComponents()
        components.scheme = "zoommtg"
        components.host = host
        components.path = "/join"
        var items = [URLQueryItem(name: "action", value: "join"), URLQueryItem(name: "confno", value: String(parts[1]))]
        if let password = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "pwd" })?.value {
            items.append(URLQueryItem(name: "pwd", value: password))
        }
        components.queryItems = items
        return components.url
    }

    /// https://<domaine Teams>/… → msteams://<domaine Teams>/… (même domaine, chemin et requête) :
    /// Teams ouvre ainsi les liens courts (/meet/<id>?p=…) comme les anciens (/l/meetup-join/…).
    /// Seulement pour un domaine Teams : un lien proposé par l'IA sous le nom « Teams » peut mener ailleurs.
    private static func teams(_ url: URL) -> URL? {
        guard MeetingLinkDetector.provider(for: url) == .teams,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.scheme = "msteams"
        return components.url
    }

    /// App placée dans la Corbeille sans être effacée : macOS la désigne encore pour ouvrir
    /// son schéma (msteams:, zoommtg:…). Soon garde alors le lien web.
    static func isInTrash(_ appURL: URL) -> Bool {
        appURL.standardizedFileURL.pathComponents.contains { $0 == ".Trash" || $0 == ".Trashes" }
    }

    /// https://<site>.webex.com/… → webex://<site>.webex.com/…
    private static func webex(_ url: URL) -> URL? {
        let text = url.absoluteString
        guard let range = text.range(of: "://") else { return nil }
        return URL(string: "webex://" + text[range.upperBound...])
    }
}
