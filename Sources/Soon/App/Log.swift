import Foundation
import os

/// Journal système (Console, `log show`). Titres, notes et adresses des réunions ne sont jamais
/// écrits en clair : interpolation `.private` (masquée hors débogage).
enum Log {
    static let subsystem = Bundle.main.bundleIdentifier ?? "com.mguyard.soon"
    static let calendar = Logger(subsystem: subsystem, category: "calendar")
    static let scheduler = Logger(subsystem: subsystem, category: "scheduler")
    static let join = Logger(subsystem: subsystem, category: "join")
    static let alert = Logger(subsystem: subsystem, category: "alert")
    static let focus = Logger(subsystem: subsystem, category: "focus")
    static let ai = Logger(subsystem: subsystem, category: "ai")
}
