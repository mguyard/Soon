import Carbon.HIToolbox
import Combine
import Foundation

/// Raccourci clavier global (codes Carbon), comme dans Recto.
struct Shortcut: Codable, Equatable, Sendable {
    var keyCode: UInt32
    var modifiers: UInt32
    /// Texte affiché, ex. « ⌃⌥J ».
    var display: String
}

enum HotKeyAction: UInt32, CaseIterable, Identifiable, Sendable {
    case join = 1
    case openMenu = 2
    case copySlots = 3

    var id: UInt32 { rawValue }

    var title: String {
        switch self {
        case .join: return L10n.t("Join the next meeting")
        case .openMenu: return L10n.t("Open the Soon menu")
        case .copySlots: return L10n.t("Copy the next available slots")
        }
    }

    /// ⌃⌥J pour rejoindre ; rien pour les autres. Soon Dev ajoute ⇧ : elle peut tourner en
    /// même temps que la version installée (un raccourci global n'appartient qu'à une seule app).
    var defaultShortcut: Shortcut? {
        guard self == .join else { return nil }
        #if DEBUG
        return Shortcut(keyCode: UInt32(kVK_ANSI_J), modifiers: UInt32(controlKey | optionKey | shiftKey), display: "⌃⌥⇧J")
        #else
        return Shortcut(keyCode: UInt32(kVK_ANSI_J), modifiers: UInt32(controlKey | optionKey), display: "⌃⌥J")
        #endif
    }
}

/// Écrans de l'alerte avant une réunion.
enum AlertScreens: String, CaseIterable, Identifiable, Sendable {
    case all, main
    var id: String { rawValue }
}

/// Réglages de l'app, enregistrés dans les préférences utilisateur. Chaque réglage s'enregistre
/// aussitôt ; AppController se met à jour à chaque changement (objectWillChange).
@MainActor
final class Preferences: ObservableObject {
    static let shared = Preferences()

    private let defaults = UserDefaults.standard

    private enum Key {
        static let displayMode = "displayMode", showIcon = "showIcon", showRemaining = "showRemaining"
        static let titleLength = "titleLength", lookaheadHours = "lookaheadHours"
        static let disabledCalendars = "disabledCalendarIDs", knownCalendars = "knownCalendarIDs"
        static let autoEnableCalendars = "autoEnableNewCalendars"
        static let hideAllDay = "hideAllDay", hideDeclined = "hideDeclined", hidePending = "hidePending"
        static let hideTentative = "hideTentative", hideFree = "hideFree", hideWithoutAttendees = "hideWithoutAttendees"
        static let hideWithoutVideoLink = "hideWithoutVideoLink", excludedKeywords = "excludedKeywords"
        static let openInNativeApp = "openInNativeApp", browser = "browserBundleID", shortcuts = "shortcuts"
        static let alertsEnabled = "alertsEnabled", alertLead = "alertLeadMinutes", snooze = "snoozeMinutes"
        static let alertScreens = "alertScreens", alertSound = "alertSound", alertOnlyVideo = "alertOnlyWithVideoLink"
        static let alertDisabledCalendars = "alertDisabledCalendarIDs", alertHidden = "alertHiddenFromScreenSharing"
        static let alertRemoval = "alertRemovalMinutes"
        static let focusEnabled = "focusEnabled", focusStart = "focusStartShortcut", focusEnd = "focusEndShortcut"
        static let focusOnlyVideo = "focusOnlyWithVideoLink"
        static let aiLinks = "aiLinksEnabled", showSummary = "showSummary", naturalSummary = "naturalSummary"
        static let workStart = "workStartMinutes", workEnd = "workEndMinutes", workdays = "workdays"
        static let lunchEnabled = "lunchEnabled", lunchStart = "lunchStartMinutes", lunchEnd = "lunchEndMinutes"
        static let slotDuration = "slotDurationMinutes", slotBuffer = "slotBufferMinutes"
        static let slotNotice = "slotNoticeMinutes", slotSpread = "slotSpread"
        static let showTomorrow = "showTomorrow", showPast = "showPast"
        static let interfaceLanguage = "interfaceLanguage", didOnboard = "didOnboard", autoCheckUpdates = "autoCheckUpdates"
    }

    // Barre des menus
    @Published var displayMode: DisplayMode { didSet { defaults.set(displayMode.rawValue, forKey: Key.displayMode) } }
    @Published var showIcon: Bool { didSet { defaults.set(showIcon, forKey: Key.showIcon) } }
    @Published var showRemaining: Bool { didSet { defaults.set(showRemaining, forKey: Key.showRemaining) } }
    @Published var titleLength: Int { didSet { defaults.set(titleLength, forKey: Key.titleLength) } }
    @Published var lookaheadHours: Int { didSet { defaults.set(lookaheadHours, forKey: Key.lookaheadHours) } }

    // Calendriers et filtres
    @Published var disabledCalendarIDs: Set<String> { didSet { defaults.set(disabledCalendarIDs.sorted(), forKey: Key.disabledCalendars) } }
    @Published var autoEnableNewCalendars: Bool { didSet { defaults.set(autoEnableNewCalendars, forKey: Key.autoEnableCalendars) } }
    @Published var hideAllDay: Bool { didSet { defaults.set(hideAllDay, forKey: Key.hideAllDay) } }
    @Published var hideDeclined: Bool { didSet { defaults.set(hideDeclined, forKey: Key.hideDeclined) } }
    @Published var hidePending: Bool { didSet { defaults.set(hidePending, forKey: Key.hidePending) } }
    @Published var hideTentative: Bool { didSet { defaults.set(hideTentative, forKey: Key.hideTentative) } }
    @Published var hideFree: Bool { didSet { defaults.set(hideFree, forKey: Key.hideFree) } }
    @Published var hideWithoutAttendees: Bool { didSet { defaults.set(hideWithoutAttendees, forKey: Key.hideWithoutAttendees) } }
    @Published var hideWithoutVideoLink: Bool { didSet { defaults.set(hideWithoutVideoLink, forKey: Key.hideWithoutVideoLink) } }
    @Published var excludedKeywords: String { didSet { defaults.set(excludedKeywords, forKey: Key.excludedKeywords) } }

    // Rejoindre
    @Published var openInNativeApp: Bool { didSet { defaults.set(openInNativeApp, forKey: Key.openInNativeApp) } }
    /// Navigateur des réunions web ; vide = navigateur par défaut.
    @Published var browserBundleID: String { didSet { defaults.set(browserBundleID, forKey: Key.browser) } }
    @Published var shortcuts: [UInt32: Shortcut] { didSet { saveShortcuts() } }

    // Alertes
    @Published var alertsEnabled: Bool { didSet { defaults.set(alertsEnabled, forKey: Key.alertsEnabled) } }
    @Published var alertLeadMinutes: Int { didSet { defaults.set(alertLeadMinutes, forKey: Key.alertLead) } }
    @Published var snoozeMinutes: Int { didSet { defaults.set(snoozeMinutes, forKey: Key.snooze) } }
    @Published var alertScreens: AlertScreens { didSet { defaults.set(alertScreens.rawValue, forKey: Key.alertScreens) } }
    @Published var alertSound: Bool { didSet { defaults.set(alertSound, forKey: Key.alertSound) } }
    @Published var alertOnlyWithVideoLink: Bool { didSet { defaults.set(alertOnlyWithVideoLink, forKey: Key.alertOnlyVideo) } }
    @Published var alertDisabledCalendarIDs: Set<String> { didSet { defaults.set(alertDisabledCalendarIDs.sorted(), forKey: Key.alertDisabledCalendars) } }
    /// Retrait automatique de l'alerte, en minutes après le début ; 0 : jamais.
    @Published var alertRemovalMinutes: Int { didSet { defaults.set(alertRemovalMinutes, forKey: Key.alertRemoval) } }
    /// Alerte invisible dans les partages et enregistrements d'écran.
    @Published var alertHiddenFromScreenSharing: Bool { didSet { defaults.set(alertHiddenFromScreenSharing, forKey: Key.alertHidden) } }

    // Concentration
    @Published var focusEnabled: Bool { didSet { defaults.set(focusEnabled, forKey: Key.focusEnabled) } }
    @Published var focusStartShortcut: String { didSet { defaults.set(focusStartShortcut, forKey: Key.focusStart) } }
    @Published var focusEndShortcut: String { didSet { defaults.set(focusEndShortcut, forKey: Key.focusEnd) } }
    @Published var focusOnlyWithVideoLink: Bool { didSet { defaults.set(focusOnlyWithVideoLink, forKey: Key.focusOnlyVideo) } }

    // Intelligence
    @Published var aiLinksEnabled: Bool { didSet { defaults.set(aiLinksEnabled, forKey: Key.aiLinks) } }
    @Published var showSummary: Bool { didSet { defaults.set(showSummary, forKey: Key.showSummary) } }
    @Published var naturalSummary: Bool { didSet { defaults.set(naturalSummary, forKey: Key.naturalSummary) } }

    // Disponibilités (créneaux disponibles et plus grand créneau libre du résumé)
    @Published var workStartMinutes: Int { didSet { defaults.set(workStartMinutes, forKey: Key.workStart) } }
    @Published var workEndMinutes: Int { didSet { defaults.set(workEndMinutes, forKey: Key.workEnd) } }
    /// Jours travaillés, numérotés comme `Calendar` : 1 = dimanche … 7 = samedi.
    @Published var workdays: Set<Int> { didSet { defaults.set(workdays.sorted(), forKey: Key.workdays) } }
    @Published var lunchEnabled: Bool { didSet { defaults.set(lunchEnabled, forKey: Key.lunchEnabled) } }
    @Published var lunchStartMinutes: Int { didSet { defaults.set(lunchStartMinutes, forKey: Key.lunchStart) } }
    @Published var lunchEndMinutes: Int { didSet { defaults.set(lunchEndMinutes, forKey: Key.lunchEnd) } }
    @Published var slotDurationMinutes: Int { didSet { defaults.set(slotDurationMinutes, forKey: Key.slotDuration) } }
    @Published var slotBufferMinutes: Int { didSet { defaults.set(slotBufferMinutes, forKey: Key.slotBuffer) } }
    @Published var slotNoticeMinutes: Int { didSet { defaults.set(slotNoticeMinutes, forKey: Key.slotNotice) } }
    @Published var slotSpread: SlotSpread { didSet { defaults.set(slotSpread.rawValue, forKey: Key.slotSpread) } }

    // Menu
    @Published var showTomorrow: Bool { didSet { defaults.set(showTomorrow, forKey: Key.showTomorrow) } }
    @Published var showPast: Bool { didSet { defaults.set(showPast, forKey: Key.showPast) } }

    // Général
    /// "system", "en" ou "fr".
    @Published var interfaceLanguage: String { didSet { applyInterfaceLanguage() } }
    @Published var didOnboard: Bool { didSet { defaults.set(didOnboard, forKey: Key.didOnboard) } }
    /// Recherche automatique des nouvelles versions (UpdateChecker).
    @Published var autoCheckUpdates: Bool { didSet { defaults.set(autoCheckUpdates, forKey: Key.autoCheckUpdates) } }

    static let lookaheadChoices = [1, 2, 3, 4, 6, 8, 12, 18, 24]
    static let titleLengthRange = 10...40
    /// Retrait de l'alerte après le début, en minutes ; 0 : jamais.
    static let alertRemovalChoices = [1, 2, 5, 10, 15, 30, 0]
    static let slotDurationChoices = [15, 30, 45, 60, 90, 120]
    static let slotBufferChoices = [0, 5, 10, 15, 30]
    static let slotNoticeChoices = [0, 60, 120, 240, 1440]

    private init() {
        // Variable locale : les propriétés de l'objet ne sont pas encore toutes initialisées.
        let defaults = UserDefaults.standard
        defaults.register(defaults: [
            Key.displayMode: DisplayMode.countdown.rawValue, Key.showIcon: true, Key.showRemaining: false,
            Key.titleLength: 20, Key.lookaheadHours: 12, Key.autoEnableCalendars: true,
            Key.hideAllDay: true, Key.hideDeclined: true, Key.hidePending: false, Key.hideTentative: false,
            Key.hideFree: true, Key.hideWithoutAttendees: false, Key.hideWithoutVideoLink: false, Key.excludedKeywords: "",
            Key.openInNativeApp: true, Key.browser: "",
            Key.alertsEnabled: true, Key.alertLead: 1, Key.snooze: 2, Key.alertScreens: AlertScreens.all.rawValue,
            Key.alertSound: true, Key.alertOnlyVideo: false, Key.alertHidden: true, Key.alertRemoval: 5,
            Key.focusEnabled: false, Key.focusStart: "", Key.focusEnd: "", Key.focusOnlyVideo: true,
            Key.aiLinks: true, Key.showSummary: true, Key.naturalSummary: false,
            Key.workStart: 9 * 60, Key.workEnd: 18 * 60, Key.workdays: [2, 3, 4, 5, 6],
            Key.lunchEnabled: true, Key.lunchStart: 12 * 60, Key.lunchEnd: 13 * 60 + 30,
            Key.slotDuration: 60, Key.slotBuffer: 0, Key.slotNotice: 60, Key.slotSpread: SlotSpread.none.rawValue,
            Key.showTomorrow: true, Key.showPast: true,
            Key.interfaceLanguage: "system", Key.didOnboard: false, Key.autoCheckUpdates: true
        ])
        displayMode = DisplayMode(rawValue: defaults.string(forKey: Key.displayMode) ?? "") ?? .countdown
        showIcon = defaults.bool(forKey: Key.showIcon)
        showRemaining = defaults.bool(forKey: Key.showRemaining)
        titleLength = min(max(defaults.integer(forKey: Key.titleLength), Self.titleLengthRange.lowerBound), Self.titleLengthRange.upperBound)
        lookaheadHours = min(max(defaults.integer(forKey: Key.lookaheadHours), 1), 24)
        disabledCalendarIDs = Set(defaults.stringArray(forKey: Key.disabledCalendars) ?? [])
        autoEnableNewCalendars = defaults.bool(forKey: Key.autoEnableCalendars)
        hideAllDay = defaults.bool(forKey: Key.hideAllDay)
        hideDeclined = defaults.bool(forKey: Key.hideDeclined)
        hidePending = defaults.bool(forKey: Key.hidePending)
        hideTentative = defaults.bool(forKey: Key.hideTentative)
        hideFree = defaults.bool(forKey: Key.hideFree)
        hideWithoutAttendees = defaults.bool(forKey: Key.hideWithoutAttendees)
        hideWithoutVideoLink = defaults.bool(forKey: Key.hideWithoutVideoLink)
        excludedKeywords = defaults.string(forKey: Key.excludedKeywords) ?? ""
        openInNativeApp = defaults.bool(forKey: Key.openInNativeApp)
        browserBundleID = defaults.string(forKey: Key.browser) ?? ""
        alertsEnabled = defaults.bool(forKey: Key.alertsEnabled)
        alertLeadMinutes = min(max(defaults.integer(forKey: Key.alertLead), 0), 10)
        snoozeMinutes = AlertPlanner.snoozeChoices.contains(defaults.integer(forKey: Key.snooze)) ? defaults.integer(forKey: Key.snooze) : 2
        alertScreens = AlertScreens(rawValue: defaults.string(forKey: Key.alertScreens) ?? "") ?? .all
        alertSound = defaults.bool(forKey: Key.alertSound)
        alertOnlyWithVideoLink = defaults.bool(forKey: Key.alertOnlyVideo)
        alertDisabledCalendarIDs = Set(defaults.stringArray(forKey: Key.alertDisabledCalendars) ?? [])
        alertHiddenFromScreenSharing = defaults.bool(forKey: Key.alertHidden)
        alertRemovalMinutes = Self.alertRemovalChoices.contains(defaults.integer(forKey: Key.alertRemoval)) ? defaults.integer(forKey: Key.alertRemoval) : 5
        focusEnabled = defaults.bool(forKey: Key.focusEnabled)
        focusStartShortcut = defaults.string(forKey: Key.focusStart) ?? ""
        focusEndShortcut = defaults.string(forKey: Key.focusEnd) ?? ""
        focusOnlyWithVideoLink = defaults.bool(forKey: Key.focusOnlyVideo)
        aiLinksEnabled = defaults.bool(forKey: Key.aiLinks)
        showSummary = defaults.bool(forKey: Key.showSummary)
        naturalSummary = defaults.bool(forKey: Key.naturalSummary)
        workStartMinutes = defaults.integer(forKey: Key.workStart)
        workEndMinutes = defaults.integer(forKey: Key.workEnd)
        workdays = Set((defaults.array(forKey: Key.workdays) as? [Int] ?? [2, 3, 4, 5, 6]).filter { (1...7).contains($0) })
        lunchEnabled = defaults.bool(forKey: Key.lunchEnabled)
        lunchStartMinutes = defaults.integer(forKey: Key.lunchStart)
        lunchEndMinutes = defaults.integer(forKey: Key.lunchEnd)
        slotDurationMinutes = Self.slotDurationChoices.contains(defaults.integer(forKey: Key.slotDuration)) ? defaults.integer(forKey: Key.slotDuration) : 60
        slotBufferMinutes = Self.slotBufferChoices.contains(defaults.integer(forKey: Key.slotBuffer)) ? defaults.integer(forKey: Key.slotBuffer) : 0
        slotNoticeMinutes = Self.slotNoticeChoices.contains(defaults.integer(forKey: Key.slotNotice)) ? defaults.integer(forKey: Key.slotNotice) : 60
        slotSpread = SlotSpread(rawValue: defaults.string(forKey: Key.slotSpread) ?? "") ?? .none
        showTomorrow = defaults.bool(forKey: Key.showTomorrow)
        showPast = defaults.bool(forKey: Key.showPast)
        interfaceLanguage = defaults.string(forKey: Key.interfaceLanguage) ?? "system"
        didOnboard = defaults.bool(forKey: Key.didOnboard)
        autoCheckUpdates = defaults.bool(forKey: Key.autoCheckUpdates)

        var loaded: [UInt32: Shortcut] = [:]
        if let data = defaults.data(forKey: Key.shortcuts),
           let decoded = try? JSONDecoder().decode([String: Shortcut].self, from: data) {
            for (key, value) in decoded { if let id = UInt32(key) { loaded[id] = value } }
        } else {
            // Premier lancement : raccourcis par défaut. Un raccourci effacé ensuite reste effacé.
            for action in HotKeyAction.allCases { loaded[action.rawValue] = action.defaultShortcut }
        }
        shortcuts = loaded
    }

    // MARK: - Valeurs regroupées pour la logique (Core)

    var displaySettings: StatusDisplaySettings {
        StatusDisplaySettings(mode: displayMode, showIcon: showIcon, showRemaining: showRemaining,
                              titleLength: titleLength, lookahead: TimeInterval(lookaheadHours * 3600))
    }

    var filterSettings: FilterSettings {
        FilterSettings(disabledCalendarIDs: disabledCalendarIDs, hideAllDay: hideAllDay, hideDeclined: hideDeclined,
                       hidePending: hidePending, hideTentative: hideTentative, hideFree: hideFree,
                       hideWithoutAttendees: hideWithoutAttendees, hideWithoutVideoLink: hideWithoutVideoLink,
                       excludedKeywords: FilterSettings.keywords(from: excludedKeywords))
    }

    var alertSettings: AlertSettings {
        AlertSettings(enabled: alertsEnabled, leadTime: TimeInterval(alertLeadMinutes * 60),
                      disabledCalendarIDs: alertDisabledCalendarIDs, onlyWithVideoLink: alertOnlyWithVideoLink,
                      removalDelay: alertRemovalMinutes == 0 ? nil : TimeInterval(alertRemovalMinutes * 60))
    }

    var focusSettings: FocusSettings {
        FocusSettings(enabled: focusEnabled, onlyWithVideoLink: focusOnlyWithVideoLink)
    }

    var workingHours: WorkingHours {
        WorkingHours(startMinutes: workStartMinutes, endMinutes: max(workEndMinutes, workStartMinutes + 30), workdays: workdays,
                     lunch: lunchEnabled && lunchStartMinutes < lunchEndMinutes ? lunchStartMinutes..<lunchEndMinutes : nil)
    }

    var slotSearch: SlotSearch {
        SlotSearch(duration: TimeInterval(slotDurationMinutes * 60), buffer: TimeInterval(slotBufferMinutes * 60),
                   minimumNotice: TimeInterval(slotNoticeMinutes * 60), spread: slotSpread)
    }

    func shortcut(for action: HotKeyAction) -> Shortcut? {
        shortcuts[action.rawValue]
    }

    // MARK: - Nouveaux calendriers

    /// Calendriers apparus depuis la dernière fois : cochés d'office, sauf si
    /// « Activer automatiquement les nouveaux calendriers » est désactivé.
    func syncCalendars(_ ids: [String]) {
        let known = Set(defaults.stringArray(forKey: Key.knownCalendars) ?? [])
        let current = Set(ids)
        let new = current.subtracting(known)
        guard !new.isEmpty || known.isEmpty else { return }
        // Tout premier passage : tous les calendriers sont cochés (réglage par défaut).
        if !known.isEmpty && !autoEnableNewCalendars {
            disabledCalendarIDs.formUnion(new)
        }
        defaults.set(known.union(current).sorted(), forKey: Key.knownCalendars)
    }

    func setCalendar(_ id: String, enabled: Bool) {
        if enabled { disabledCalendarIDs.remove(id) } else { disabledCalendarIDs.insert(id) }
    }

    func setAlert(forCalendar id: String, enabled: Bool) {
        if enabled { alertDisabledCalendarIDs.remove(id) } else { alertDisabledCalendarIDs.insert(id) }
    }

    private func saveShortcuts() {
        let encodable = Dictionary(uniqueKeysWithValues: shortcuts.map { (String($0.key), $0.value) })
        if let data = try? JSONEncoder().encode(encodable) {
            defaults.set(data, forKey: Key.shortcuts)
        }
    }

    /// Langue forcée de l'interface : prise en compte au prochain lancement (comme dans Recto).
    private func applyInterfaceLanguage() {
        defaults.set(interfaceLanguage, forKey: Key.interfaceLanguage)
        if interfaceLanguage == "system" {
            defaults.removeObject(forKey: "AppleLanguages")
        } else {
            defaults.set([interfaceLanguage], forKey: "AppleLanguages")
        }
    }
}
