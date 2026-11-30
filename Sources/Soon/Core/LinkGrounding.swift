import Foundation

/// Garde-fou d'Apple Intelligence : un lien proposé par le modèle n'est retenu que s'il est
/// une adresse https et qu'il figure tel quel dans le texte de l'invitation (Safe Links et
/// autres enveloppes retirées). Le modèle ne peut donc rien inventer. Pour un service inconnu,
/// le menu et l'alerte affichent le nom du site (MeetingLink.displayName). Logique pure, testée.
enum LinkGrounding {
    static func accept(proposedURL: String?, providerName: String?, sourceText: String) -> MeetingLink? {
        guard let proposed = proposedURL?.trimmingCharacters(in: .whitespacesAndNewlines), !proposed.isEmpty else { return nil }
        let candidate = LinkUnwrapper.unwrap(LinkUnwrapper.trimTrailingPunctuation(proposed))
        guard let url = URL(string: candidate), url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        guard appearsVerbatim(candidate, in: sourceText) else { return nil }
        let provider = MeetingLinkDetector.provider(for: url) ?? provider(named: providerName)
        return MeetingLink(provider: provider, webURL: url, source: .ai)
    }

    /// L'adresse est-elle présente telle quelle et en entier (pas seulement son début), dans le
    /// texte brut ou parmi ses adresses désenveloppées ?
    static func appearsVerbatim(_ link: String, in text: String) -> Bool {
        if MeetingLinkDetector.candidates(in: text).contains(link) { return true }
        return containsWhole(link, in: text) || containsWhole(link, in: InvitationText.normalized(text))
    }

    /// Présente, et suivie de la fin du texte ou d'un caractère qui termine une adresse.
    private static func containsWhole(_ link: String, in text: String) -> Bool {
        var searchStart = text.startIndex
        while let range = text.range(of: link, range: searchStart..<text.endIndex) {
            // Début d'adresse : pas collée à la fin d'une autre (« …?u=https://… »).
            if range.lowerBound > text.startIndex {
                let previous = text[text.index(before: range.lowerBound)]
                guard previous.isWhitespace || "<>\"'([".contains(previous) else {
                    searchStart = range.upperBound
                    continue
                }
            }
            guard range.upperBound < text.endIndex else { return true }
            let next = text[range.upperBound]
            let following = text.index(after: range.upperBound) < text.endIndex ? text[text.index(after: range.upperBound)] : " "
            if next.isWhitespace || "<>\"'()[]".contains(next) { return true }
            // Ponctuation de fin de phrase (« …/4821. »), pas d'adresse qui continue.
            if ".,;:!?".contains(next) && (following.isWhitespace || "<>\"')".contains(following)) { return true }
            searchStart = range.upperBound
        }
        return false
    }

    /// Nom de service donné par le modèle (« Zoom », « BlueJeans »…) : connu, ou « autre ».
    static func provider(named name: String?) -> MeetingProvider {
        guard let name = name?.lowercased() else { return .other }
        let aliases: [(String, MeetingProvider)] = [
            ("teams", .teams), ("zoom", .zoom), ("meet", .meet), ("webex", .webex), ("slack", .slack),
            ("facetime", .facetime), ("goto", .gotomeeting), ("whereby", .whereby), ("jitsi", .jitsi), ("chime", .chime)
        ]
        return aliases.first { name.contains($0.0) }?.1 ?? .other
    }

    /// Texte confié au modèle, ramené à sa fenêtre de contexte : début et fin gardés si trop long.
    static func trimmedForModel(_ text: String, limit: Int = 6000) -> String {
        let normalized = InvitationText.normalized(text)
        guard normalized.count > limit else { return normalized }
        let head = normalized.prefix(limit * 2 / 3)
        let tail = normalized.suffix(limit / 3)
        return head + "\n…\n" + tail
    }
}
