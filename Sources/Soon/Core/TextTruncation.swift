import Foundation

/// Raccourcit un titre pour la barre des menus ou l'agenda. Compte en caractères perçus
/// (graphèmes) : un emoji ou une lettre accentuée n'est jamais coupé. Logique pure, testée.
enum TextTruncation {
    static let ellipsis = "…"

    static func truncate(_ text: String, maxCharacters: Int) -> String {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard maxCharacters > 0 else { return "" }
        guard clean.count > maxCharacters else { return clean }
        let kept = clean.prefix(max(1, maxCharacters - 1))
        return kept.trimmingCharacters(in: .whitespaces) + ellipsis
    }
}
