import Foundation
import FoundationModels

// Apple Intelligence (modèle embarqué, sur le Mac uniquement) en dernier recours, quand la
// détection par règles ne trouve aucun lien. Le résultat passe par LinkGrounding : un lien
// qui ne figure pas tel quel dans l'invitation est rejeté.

/// Ce que le modèle doit produire (schéma de la spec).
@Generable
struct ExtractedAccess {
    @Guide(description: "The URL to join the online meeting, copied exactly from the text, or nil if none")
    var joinURL: String?
    @Guide(description: "Meeting platform name if identifiable")
    var provider: String?
}

enum AIAvailability: Equatable, Sendable {
    case available
    case unavailable(String)

    var isAvailable: Bool { self == .available }
}

enum AppleIntelligence {
    /// Disponibilité du modèle, avec la raison en clair (comme dans Recto).
    static var availability: AIAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return .available
        case .unavailable(.deviceNotEligible):
            return .unavailable(L10n.t("This Mac doesn't support Apple Intelligence."))
        case .unavailable(.appleIntelligenceNotEnabled):
            return .unavailable(L10n.t("Apple Intelligence is turned off in System Settings."))
        case .unavailable(.modelNotReady):
            return .unavailable(L10n.t("The Apple Intelligence model is still downloading."))
        case .unavailable(_):
            return .unavailable(L10n.t("Apple Intelligence is unavailable."))
        }
    }

    /// Langue de l'interface de Soon (« fr » ou « en »), pour les phrases du modèle.
    static var interfaceLanguage: String {
        Bundle.main.preferredLocalizations.first == "fr" ? "French" : "English"
    }
}

enum AILinkExtractor {
    static let instructions = """
    You find the link to join an online meeting in a calendar invitation. The text may be in any language.
    Rules:
    - Return the URL exactly as it appears in the text: never invent, shorten, complete or rewrite it.
    - Only return a link that joins the meeting (video call, web conference). Ignore links to help pages, \
    downloads, meeting options, maps, documents, unsubscribe links and phone numbers.
    - If there is no such link, return nil.
    """

    /// Résultat brut du modèle (adresse et service proposés), avant le garde-fou.
    static func extract(title: String, body: String) async throws -> (url: String?, provider: String?) {
        let session = LanguageModelSession(instructions: instructions)
        let prompt = "Meeting: \(title)\nInvitation:\n\"\"\"\n\(LinkGrounding.trimmedForModel(body))\n\"\"\""
        let response = try await session.respond(to: prompt, generating: ExtractedAccess.self,
                                                  options: GenerationOptions(samplingMode: .greedy))
        return (response.content.joinURL, response.content.provider)
    }
}

/// Phrase naturelle du résumé du jour, à partir des seules statistiques (jamais du contenu des
/// réunions). Au plus 90 caractères ; sinon, le modèle de phrase par défaut est gardé.
enum DaySummaryPhraser {
    static let maximumLength = 90

    static func phrase(stats: String, language: String) async -> String? {
        let session = LanguageModelSession(instructions: """
        You write one short, friendly sentence that sums up a person's day of meetings, from statistics only. \
        Write in \(language). At most 80 characters. No emoji, no quotes, no greeting.
        """)
        do {
            let response = try await session.respond(to: "Statistics: \(stats)", options: GenerationOptions(samplingMode: .greedy))
            return validated(response.content)
        } catch {
            Log.ai.error("Résumé du jour : \(error.localizedDescription, privacy: .private)")
            return nil
        }
    }

    /// Une seule ligne, sans guillemets, pas trop longue.
    static func validated(_ text: String) -> String? {
        let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"“”«»"))
            .trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty, !line.contains("\n"), line.count <= maximumLength else { return nil }
        return line
    }
}
