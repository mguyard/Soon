import Foundation

/// Concentration pendant les réunions. macOS ne laisse pas une app tierce changer de mode de
/// Concentration : Soon lance deux raccourcis choisis par l'utilisateur (app Raccourcis, action
/// « Définir la concentration »), avec l'outil `shortcuts`. D'où l'app non sandboxée.
enum FocusAutomation {
    static let tool = URL(fileURLWithPath: "/usr/bin/shortcuts")
    static let timeout: TimeInterval = 10

    enum Failure: LocalizedError {
        case timedOut, failed(String), launch(String)

        var errorDescription: String? {
            switch self {
            case .timedOut: return L10n.t("The shortcut took more than 10 seconds.")
            case .failed(let detail): return detail.isEmpty ? L10n.t("The shortcut failed.") : detail
            case .launch(let detail): return detail
            }
        }
    }

    /// Noms des raccourcis de l'utilisateur.
    static func listShortcuts() async -> [String] {
        let output = (try? await execute(["list"])) ?? ""
        return output.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        }
    }

    static func run(_ name: String) async throws {
        _ = try await execute(["run", name])
    }

    /// Lance l'outil hors du fil principal, avec un délai maximal de 10 s.
    static func execute(_ arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: runSynchronously(arguments))
            }
        }
    }

    /// Lance le raccourci sans attendre la fin (fermeture de Soon) : le processus lui survit.
    static func launchDetached(_ name: String) {
        let process = Process()
        process.executableURL = tool
        process.arguments = ["run", name]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }

    /// Sorties lues au fil de l'eau, dans un fil à part : une longue liste de raccourcis ne
    /// remplit jamais le tuyau (l'outil resterait bloqué jusqu'au délai maximal).
    private final class Collector: @unchecked Sendable {
        private let lock = NSLock()
        private var data = Data()
        private let done = DispatchSemaphore(value: 0)

        init(_ handle: FileHandle) {
            DispatchQueue.global(qos: .utility).async { [self] in
                let all = handle.readDataToEndOfFile()
                lock.lock()
                data = all
                lock.unlock()
                done.signal()
            }
        }

        func text(waitingAtMost seconds: TimeInterval) -> String {
            _ = done.wait(timeout: .now() + seconds)
            lock.lock()
            defer { lock.unlock() }
            return String(decoding: data, as: UTF8.self)
        }
    }

    private static func runSynchronously(_ arguments: [String]) -> Result<String, Error> {
        let process = Process()
        process.executableURL = tool
        process.arguments = arguments
        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        do {
            try process.run()
        } catch {
            return .failure(Failure.launch(error.localizedDescription))
        }
        let outputText = Collector(output.fileHandleForReading)
        let errorText = Collector(errors.fileHandleForReading)
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning {
            process.terminate()
            return .failure(Failure.timedOut)
        }
        guard process.terminationStatus == 0 else {
            return .failure(Failure.failed(errorText.text(waitingAtMost: 1).trimmingCharacters(in: .whitespacesAndNewlines)))
        }
        return .success(outputText.text(waitingAtMost: 1))
    }
}
