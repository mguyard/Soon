import Foundation

/// Retire les redirections de sécurité qui enveloppent les liens des invitations :
/// Microsoft Safe Links, Proofpoint (urldefense v2 et v3), redirection Google.
/// Une invitation transférée deux fois peut être enveloppée plusieurs fois. Logique pure, testée.
enum LinkUnwrapper {
    /// Nombre maximal d'enveloppes retirées (garde-fou contre une boucle).
    private static let maximumDepth = 6

    /// Lien d'origine, toutes enveloppes retirées.
    static func unwrap(_ link: String) -> String {
        var current = link
        for _ in 0..<maximumDepth {
            guard let inner = unwrapOnce(current) else { break }
            current = trimTrailingPunctuation(inner)
        }
        return current
    }

    /// Retire une seule enveloppe, ou `nil` si le lien n'est pas enveloppé.
    static func unwrapOnce(_ link: String) -> String? {
        guard let host = host(of: link) else { return nil }
        if host.hasSuffix("safelinks.protection.outlook.com") {
            return queryValue("url", in: link)
        }
        if host == "urldefense.com" || host == "www.urldefense.com" {
            return proofpointV3(link)
        }
        if host == "urldefense.proofpoint.com" {
            return queryValue("u", in: link, decode: false).map(proofpointV2Decode)
        }
        if host == "www.google.com" || host == "google.com" {
            guard path(of: link) == "/url" else { return nil }
            return queryValue("q", in: link) ?? queryValue("url", in: link)
        }
        return nil
    }

    /// Ponctuation collée à la fin d'une adresse dans un texte : « (lien : https://…). »
    static func trimTrailingPunctuation(_ link: String) -> String {
        var result = Substring(link)
        let trailing: Set<Character> = [".", ",", ";", ":", ")", ">", "]", "\"", "'", "!", "?", "»", "”", "’"]
        while let last = result.last, trailing.contains(last) {
            // Une parenthèse fermante qui a son ouvrante dans l'adresse en fait partie.
            if last == ")", result.filter({ $0 == "(" }).count >= result.filter({ $0 == ")" }).count { break }
            result = result.dropLast()
        }
        return String(result)
    }

    // MARK: - Proofpoint

    /// v3 : « https://urldefense.com/v3/__https://exemple.com/…__;!!… » — l'adresse est entre « __ ».
    private static func proofpointV3(_ link: String) -> String? {
        guard let start = link.range(of: "/v3/__") else { return nil }
        let rest = link[start.upperBound...]
        guard let end = rest.range(of: "__") else { return nil }
        let inner = String(rest[..<end.lowerBound])
        return inner.isEmpty ? nil : inner
    }

    /// v2 : « u=https-3A__exemple.com_chemin » — « _ » remplace « / », « -XX » remplace « %XX ».
    static func proofpointV2Decode(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "_", with: "/").replacingOccurrences(of: "-", with: "%")
        return escaped.removingPercentEncoding ?? value
    }

    // MARK: - Analyse de l'adresse (sans URLComponents : les adresses enveloppées sont parfois mal formées)

    static func host(of link: String) -> String? {
        guard let schemeEnd = link.range(of: "://") else { return nil }
        let rest = link[schemeEnd.upperBound...]
        let end = rest.firstIndex(where: { "/?#".contains($0) }) ?? rest.endIndex
        var host = rest[..<end]
        if let at = host.lastIndex(of: "@") { host = host[host.index(after: at)...] }
        if let colon = host.firstIndex(of: ":") { host = host[..<colon] }
        return host.isEmpty ? nil : host.lowercased()
    }

    private static func path(of link: String) -> String {
        guard let schemeEnd = link.range(of: "://") else { return "" }
        let rest = link[schemeEnd.upperBound...]
        guard let slash = rest.firstIndex(of: "/") else { return "" }
        let path = rest[slash...]
        let end = path.firstIndex(where: { "?#".contains($0) }) ?? path.endIndex
        return String(path[..<end])
    }

    /// Valeur d'un paramètre de la requête, décodée une fois (sauf `decode: false`).
    static func queryValue(_ name: String, in link: String, decode: Bool = true) -> String? {
        guard let question = link.firstIndex(of: "?") else { return nil }
        var query = link[link.index(after: question)...]
        if let hash = query.firstIndex(of: "#") { query = query[..<hash] }
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1)
            guard parts.count == 2, parts[0].lowercased() == name.lowercased() else { continue }
            let raw = String(parts[1])
            guard decode else { return raw }
            return raw.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? raw
        }
        return nil
    }
}
