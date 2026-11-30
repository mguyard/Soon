import Foundation

/// File d'attente d'Apple Intelligence : une requête à la fois, en arrière-plan, priorité basse,
/// uniquement pour les réunions des prochaines 24 h sans lien trouvé mais avec un texte.
/// Les résultats sont gardés en mémoire et sur disque (Application Support, 7 jours) : une
/// réunion inchangée n'est jamais redemandée.
@MainActor
final class AILinkQueue {
    /// Entrée du cache, enregistrée en JSON :
    /// `{"entries": {"<id>|<modification>": {"url": "https://…" ou null, "provider": "zoom", "date": "2026-12-01T10:00:00Z"}}}`
    struct Entry: Codable, Equatable {
        let url: String?
        let provider: String?
        let date: Date
    }

    private struct CacheFile: Codable {
        var entries: [String: Entry]
    }

    static let retention: TimeInterval = 7 * 86_400

    private var entries: [String: Entry] = [:]
    private var pending: [Meeting] = []
    private var worker: Task<Void, Never>?
    /// Échecs passagers (modèle pas prêt, requête refusée) : nouvel essai une heure plus tard,
    /// gardés en mémoire seulement.
    private var failures: [String: Date] = [:]
    static let retryDelay: TimeInterval = 3600
    /// Appelé quand un nouveau lien est trouvé.
    var onResult: (() -> Void)?

    private let fileURL: URL? = {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return base.appendingPathComponent(Bundle.main.bundleIdentifier ?? "com.mguyard.soon", isDirectory: true)
            .appendingPathComponent("ai-links.json")
    }()

    init() {
        load()
    }

    static func key(for meeting: Meeting) -> String {
        meeting.id + "|" + String(Int(meeting.lastModified?.timeIntervalSince1970 ?? 0))
    }

    /// Lien trouvé auparavant par le modèle, s'il y en a un.
    func cachedLink(for meeting: Meeting) -> MeetingLink? {
        guard let entry = entries[Self.key(for: meeting)], let text = entry.url, let url = URL(string: text) else { return nil }
        return MeetingLink(provider: MeetingProvider(rawValue: entry.provider ?? "") ?? .other, webURL: url, source: .ai)
    }

    /// Ajoute à la file les réunions qui en ont besoin.
    func enqueue(_ meetings: [Meeting], now: Date) {
        let horizon = now.addingTimeInterval(86_400)
        let candidates = meetings.filter { meeting in
            meeting.link == nil && !meeting.showsAsAllDay && meeting.end > now && meeting.start < horizon
                && !(meeting.notes ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && entries[Self.key(for: meeting)] == nil
                && (failures[Self.key(for: meeting)].map { now.timeIntervalSince($0) > Self.retryDelay } ?? true)
        }
        let queued = Set(pending.map(Self.key(for:)))
        pending.append(contentsOf: candidates.filter { !queued.contains(Self.key(for: $0)) })
        startIfNeeded()
    }

    /// Vide la file. La requête en cours se termine (le modèle ne s'interrompt pas) : la tâche
    /// reste référencée jusque-là, pour qu'une seule requête tourne à la fois.
    func cancel() {
        worker?.cancel()
        pending.removeAll()
    }

    private func startIfNeeded() {
        guard worker == nil, !pending.isEmpty else { return }
        worker = Task(priority: .utility) { [weak self] in
            while !Task.isCancelled, let self, let meeting = self.pending.first {
                self.pending.removeFirst()
                await self.process(meeting)
            }
            self?.worker = nil
            // Réunions ajoutées pendant la fin d'une requête annulée.
            self?.startIfNeeded()
        }
    }

    private func process(_ meeting: Meeting) async {
        let body = [meeting.location, meeting.notes].compactMap { $0 }.joined(separator: "\n")
        do {
            let result = try await AILinkExtractor.extract(title: meeting.title, body: body)
            let link = LinkGrounding.accept(proposedURL: result.url, providerName: result.provider, sourceText: body)
            if result.url != nil && link == nil {
                Log.ai.info("Lien proposé rejeté (absent du texte)")
            }
            entries[Self.key(for: meeting)] = Entry(url: link?.webURL.absoluteString, provider: link?.provider.rawValue, date: Date())
            save()
            if link != nil { onResult?() }
        } catch is CancellationError {
            // Fonction désactivée pendant la requête : rien n'est retenu.
        } catch {
            // Échec passager (modèle pas prêt, requête refusée) : nouvel essai plus tard, rien sur disque.
            Log.ai.error("Recherche de lien : \(error.localizedDescription, privacy: .private)")
            failures[Self.key(for: meeting)] = Date()
        }
    }

    // MARK: - Fichier

    private func load() {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(CacheFile.self, from: data) else { return }
        let limit = Date().addingTimeInterval(-Self.retention)
        entries = file.entries.filter { $0.value.date > limit }
    }

    private func save() {
        guard let fileURL else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.sortedKeys]
            let limit = Date().addingTimeInterval(-Self.retention)
            try encoder.encode(CacheFile(entries: entries.filter { $0.value.date > limit })).write(to: fileURL, options: .atomic)
        } catch {
            Log.ai.error("Cache des liens : \(error.localizedDescription, privacy: .public)")
        }
    }
}
