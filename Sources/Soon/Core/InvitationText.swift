import Foundation

/// Texte d'une invitation prêt pour la recherche de liens : HTML réduit à du texte (en gardant
/// les adresses des liens), entités décodées, URL coupées sur plusieurs lignes recollées.
/// Logique pure, testée.
enum InvitationText {
    /// Le texte contient-il des balises HTML (corps Outlook, Exchange, Google) ?
    /// Une vraie balise se termine par un blanc, « / » ou « > » : « <p.dupont@exemple.fr> » n'en est pas une.
    static func looksLikeHTML(_ text: String) -> Bool {
        text.range(of: #"<(html|body|div|p|br|a|span|table|font|meta)(\s|/|>)"#,
                   options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Texte simple, prêt pour la recherche de liens.
    static func normalized(_ text: String) -> String {
        var result = looksLikeHTML(text) ? plainText(fromHTML: text) : text
        result = joinBracketedURLs(result)
        return result
    }

    /// Réduit un corps HTML à du texte. L'adresse de chaque lien est placée devant son texte :
    /// le lien d'une invitation est souvent caché derrière « Rejoindre la réunion ».
    static func plainText(fromHTML html: String) -> String {
        var text = html
        text = replacing(#"<!--.*?-->"#, in: text, with: " ")
        text = replacing(#"<(style|script|head)\b[^>]*>.*?</\1\s*>"#, in: text, with: " ")
        text = replacing(#"<a\b[^>]*?\bhref\s*=\s*"([^"]*)"[^>]*>"#, in: text, with: " $1 ")
        text = replacing(#"<a\b[^>]*?\bhref\s*=\s*'([^']*)'[^>]*>"#, in: text, with: " $1 ")
        text = replacing(#"<(br|/p|/div|/tr|/li|/h[1-6])\b[^>]*>"#, in: text, with: "\n")
        // Toutes les balises, sauf une adresse entre chevrons (« <https://…> ») restée en texte.
        text = replacing(#"<(?!(?:https?|zoommtg|msteams)://)[^>]+>"#, in: text, with: " ")
        return decodeEntities(text)
    }

    /// Entités HTML courantes : nommées (&amp;, &nbsp;…) et numériques (&#58;, &#x3A;).
    static func decodeEntities(_ text: String) -> String {
        guard text.contains("&") else { return text }
        let named: [String: String] = [
            "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
            "#39": "'", "ndash": "–", "mdash": "—", "hellip": "…", "eacute": "é", "egrave": "è",
            "agrave": "à", "ecirc": "ê", "ccedil": "ç", "rsquo": "’", "lsquo": "‘"
        ]
        var output = ""
        var index = text.startIndex
        while index < text.endIndex {
            let character = text[index]
            guard character == "&",
                  let semicolon = text[index...].prefix(12).firstIndex(of: ";") else {
                output.append(character)
                index = text.index(after: index)
                continue
            }
            let name = String(text[text.index(after: index)..<semicolon])
            if let value = named[name.lowercased()] ?? numericEntity(name) {
                output += value
                index = text.index(after: semicolon)
            } else {
                output.append(character)
                index = text.index(after: index)
            }
        }
        return output
    }

    private static func numericEntity(_ name: String) -> String? {
        guard name.hasPrefix("#") else { return nil }
        let digits = name.dropFirst()
        let value = digits.hasPrefix("x") || digits.hasPrefix("X")
            ? UInt32(digits.dropFirst(), radix: 16)
            : UInt32(digits, radix: 10)
        return value.flatMap(Unicode.Scalar.init).map { String(Character($0)) }
    }

    /// Outlook (texte brut) coupe les longues adresses entre chevrons : « <https://…\n…> ».
    /// On retire les blancs à l'intérieur des chevrons pour recoller l'adresse.
    static func joinBracketedURLs(_ text: String) -> String {
        guard text.contains("<") else { return text }
        guard let regex = bracketedURL else { return text }
        let source = text as NSString
        var output = ""
        var last = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            output += source.substring(with: NSRange(location: last, length: match.range.location - last))
            let inner = source.substring(with: match.range(at: 1))
            output += "<" + inner.filter { !$0.isWhitespace } + ">"
            last = match.range.location + match.range.length
        }
        output += source.substring(from: last)
        return output
    }

    private static func replacing(_ pattern: String, in text: String, with template: String) -> String {
        guard let regex = compiled(pattern) else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    // MARK: - Expressions compilées une seule fois

    // NSRegularExpression est sûre entre fils (documentation Apple) ; le cache est protégé par un verrou.
    private static let bracketedURL = try? NSRegularExpression(
        pattern: #"<((?:https?|zoommtg|msteams)://[^<>]*)>"#, options: [.caseInsensitive])
    nonisolated(unsafe) private static var cache: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()

    static func compiled(_ pattern: String, options: NSRegularExpression.Options = [.caseInsensitive, .dotMatchesLineSeparators]) -> NSRegularExpression? {
        lock.lock()
        defer { lock.unlock() }
        let key = "\(options.rawValue)|\(pattern)"
        if let regex = cache[key] { return regex }
        let regex = try? NSRegularExpression(pattern: pattern, options: options)
        cache[key] = regex
        return regex
    }
}
