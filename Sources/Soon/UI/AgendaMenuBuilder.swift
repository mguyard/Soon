import AppKit

/// Élément de menu qui porte son action (pas de sélecteur à déclarer pour chaque ligne).
@MainActor
final class ActionMenuItem: NSMenuItem {
    private let handler: @MainActor () -> Void

    init(_ title: String, key: String = "", handler: @escaping @MainActor () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
    }

    required init(coder: NSCoder) { fatalError("init(coder:) non utilisé") }

    @objc private func fire() {
        handler()
    }
}

/// Sous-menu construit à son ouverture : les créneaux disponibles lisent deux semaines de
/// Calendrier, inutile de le faire à chaque ouverture du menu principal.
@MainActor
final class LazyMenu: NSMenu, NSMenuDelegate {
    private let builder: @MainActor (NSMenu) -> Void

    init(builder: @escaping @MainActor (NSMenu) -> Void) {
        self.builder = builder
        super.init(title: "")
        autoenablesItems = false
        delegate = self
    }

    required init(coder: NSCoder) { fatalError("init(coder:) non utilisé") }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        builder(menu)
    }
}

/// Ce dont le menu a besoin, réuni au moment de son ouverture.
@MainActor
struct AgendaContext {
    let meetings: [Meeting]
    let now: Date
    let formatter: CountdownFormatter
    let access: CalendarService.Access
    let summary: String?
    let showPast: Bool
    let showTomorrow: Bool
    let update: UpdateChecker.Release?
    let showDiagnostics: Bool
    let join: (Meeting) -> Void
    let openInCalendar: (Meeting) -> Void
    let requestAccess: () -> Void
    let openSettings: () -> Void
    let copyDiagnostics: () -> Void
    /// Durée des créneaux disponibles, en minutes.
    let slotMinutes: Int
    let freeSlots: () -> [DateInterval]
    let copySlots: ([DateInterval]) -> Void
    let openAvailability: () -> Void
    /// Réglages › À propos, où se trouve la nouvelle version.
    var openAbout: () -> Void = {}
    /// Compte de chaque calendrier (identifiant → « iCloud », « Exchange »…), pour la bulle d'aide.
    var calendarAccounts: [String: String] = [:]
}

/// Menu de l'agenda du jour : résumé, en cours, à venir, plus tôt aujourd'hui, demain.
@MainActor
enum AgendaMenuBuilder {
    static let titleLength = 40

    static func build(_ menu: NSMenu, context: AgendaContext) {
        menu.removeAllItems()
        if context.access != .granted {
            addAccessItems(to: menu, context: context)
        } else {
            addAgenda(to: menu, context: context)
        }
        menu.addItem(.separator())
        if let update = context.update {
            menu.addItem(ActionMenuItem(L10n.f("Soon %@ is available…", update.version)) { context.openAbout() })
        }
        menu.addItem(ActionMenuItem(L10n.t("Settings…"), key: ",") { context.openSettings() })
        if context.showDiagnostics {
            menu.addItem(ActionMenuItem(L10n.t("Copy Diagnostics")) { context.copyDiagnostics() })
        }
        let quit = NSMenuItem(title: L10n.t("Quit Soon"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private static func addAccessItems(to menu: NSMenu, context: AgendaContext) {
        let info = NSMenuItem(title: L10n.t("Calendar access needed"), action: nil, keyEquivalent: "")
        info.isEnabled = false
        info.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
        menu.addItem(info)
        let title = context.access == .notDetermined ? L10n.t("Allow Access to Calendar…") : L10n.t("Open System Settings")
        menu.addItem(ActionMenuItem(title) { context.requestAccess() })
    }

    private static func addAgenda(to menu: NSMenu, context: AgendaContext) {
        let calendar = context.formatter.calendar
        let today = Scheduler.dayBounds(of: context.now, calendar: calendar)
        let tomorrowEnd = calendar.date(byAdding: .day, value: 1, to: today.end) ?? today.end.addingTimeInterval(86_400)
        let todays = context.meetings.filter { $0.start < today.end && $0.end > today.start }
        let timed = Scheduler.timed(todays)
        let allDay = todays.filter(\.showsAsAllDay)
        let inProgress = timed.filter { $0.isInProgress(at: context.now) }
        let upcoming = timed.filter { $0.start > context.now }
        let earlier = timed.filter { $0.end <= context.now && $0.start >= today.start }

        if let summary = context.summary {
            let item = NSMenuItem(title: summary, action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
            menu.addItem(.separator())
        }
        if !allDay.isEmpty {
            menu.addItem(.sectionHeader(title: L10n.t("All Day")))
            allDay.forEach { addRow($0, to: menu, context: context, past: false, allDay: true) }
        }
        if !inProgress.isEmpty {
            menu.addItem(.sectionHeader(title: L10n.t("In Progress")))
            inProgress.forEach { addRow($0, to: menu, context: context, past: false) }
        }
        if !upcoming.isEmpty {
            menu.addItem(.sectionHeader(title: L10n.t("Next")))
            upcoming.forEach { addRow($0, to: menu, context: context, past: false) }
        } else if inProgress.isEmpty {
            let empty = NSMenuItem(title: L10n.t("No more meetings today"), action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        }
        if context.showPast && !earlier.isEmpty {
            menu.addItem(.separator())
            let submenu = NSMenu()
            submenu.autoenablesItems = false
            earlier.forEach { addRow($0, to: submenu, context: context, past: true) }
            let item = NSMenuItem(title: L10n.t("Earlier Today"), action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        if context.showTomorrow {
            if !(context.showPast && !earlier.isEmpty) { menu.addItem(.separator()) }
            let tomorrow = Scheduler.timed(context.meetings.filter { $0.start >= today.end && $0.start < tomorrowEnd })
            let submenu = NSMenu()
            submenu.autoenablesItems = false
            if tomorrow.isEmpty {
                let none = NSMenuItem(title: L10n.t("No meetings"), action: nil, keyEquivalent: "")
                none.isEnabled = false
                submenu.addItem(none)
            } else {
                tomorrow.forEach { addRow($0, to: submenu, context: context, past: false) }
            }
            let item = NSMenuItem(title: L10n.t("Tomorrow"), action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        addSlots(to: menu, context: context)
    }

    /// Prochains créneaux disponibles : clic sur un créneau pour le copier, ou les trois d'un coup.
    private static func addSlots(to menu: NSMenu, context: AgendaContext) {
        let item = NSMenuItem(title: L10n.t("Available Slots"), action: nil, keyEquivalent: "")
        item.image = NSImage(systemSymbolName: "calendar.badge.clock", accessibilityDescription: nil)
        item.submenu = LazyMenu { submenu in
            let slots = context.freeSlots()
            let now = Date()
            submenu.addItem(.sectionHeader(title: L10n.f("%@ slots, click to copy", context.formatter.spoken(minutes: context.slotMinutes))))
            if slots.isEmpty {
                let none = NSMenuItem(title: L10n.t("No available slot in the next two weeks"), action: nil, keyEquivalent: "")
                none.isEnabled = false
                submenu.addItem(none)
            }
            for slot in slots {
                let row = ActionMenuItem("") { context.copySlots([slot]) }
                row.attributedTitle = rowTitle(time: FreeSlotFormatter.menuDay(slot.start, now: now, formatter: context.formatter),
                                               title: context.formatter.range(slot.start, slot.end), past: false)
                row.toolTip = FreeSlotFormatter.fullDay(slot.start, formatter: context.formatter)
                submenu.addItem(row)
            }
            submenu.addItem(.separator())
            if slots.count > 1 {
                submenu.addItem(ActionMenuItem(L10n.f("Copy All %lld Slots", Int64(slots.count))) { context.copySlots(slots) })
            }
            submenu.addItem(ActionMenuItem(L10n.t("Availability Settings…")) { context.openAvailability() })
        }
        menu.addItem(.separator())
        menu.addItem(item)
    }

    /// Ligne d'une réunion : pastille du calendrier, horaire, titre, service. Clic : rejoindre ;
    /// ⌥-clic (élément alternatif) : ouvrir dans Calendrier.
    private static func addRow(_ meeting: Meeting, to menu: NSMenu, context: AgendaContext, past: Bool, allDay: Bool = false) {
        let time = allDay ? L10n.t("All day") : context.formatter.range(meeting.start, meeting.end)
        let title = TextTruncation.truncate(meeting.displayTitle, maxCharacters: titleLength)
        let provider = meeting.link.map { $0.displayName + ($0.source == .ai ? " ✦" : "") }

        let primary = ActionMenuItem("") { context.join(meeting) }
        primary.attributedTitle = rowTitle(time: time, title: title, past: past, color: meeting.calendarColor)
        primary.badge = NSMenuItemBadge(string: provider ?? "—")
        // Bulle d'aide : le calendrier et son compte (la pastille n'en montre que la couleur), et le
        // titre complet seulement s'il est tronqué dans la ligne.
        let calendarLine = calendarDescription(meeting, accounts: context.calendarAccounts)
        var tooltip: [String] = []
        if title != meeting.displayTitle { tooltip.append(meeting.displayTitle) }
        if let calendarLine { tooltip.append(calendarLine) }
        if meeting.link?.source == .ai { tooltip.append(L10n.t("Link found by Apple Intelligence")) }
        primary.toolTip = tooltip.isEmpty ? nil : tooltip.joined(separator: "\n")
        menu.addItem(primary)

        let alternate = ActionMenuItem("") { context.openInCalendar(meeting) }
        alternate.attributedTitle = rowTitle(time: time, title: title, past: past, color: meeting.calendarColor)
        alternate.badge = NSMenuItemBadge(string: L10n.t("Calendar"))
        alternate.isAlternate = true
        alternate.keyEquivalentModifierMask = [.option]
        alternate.toolTip = ([L10n.t("Open in Calendar")] + [calendarLine].compactMap { $0 }).joined(separator: "\n")
        menu.addItem(alternate)
    }

    /// « Calendrier : Travail (Exchange) ».
    private static func calendarDescription(_ meeting: Meeting, accounts: [String: String]) -> String? {
        guard !meeting.calendarTitle.isEmpty else { return nil }
        guard let account = accounts[meeting.calendarID], !account.isEmpty, account != meeting.calendarTitle else {
            return L10n.f("Calendar: %@", meeting.calendarTitle)
        }
        return L10n.f("Calendar: %@ (%@)", meeting.calendarTitle, account)
    }

    /// Pastille du calendrier, heure, titre. La pastille est dans le texte : macOS 26 et suivants
    /// n'affichent plus l'image (`NSMenuItem.image`) des éléments d'un menu comme celui-ci.
    private static func rowTitle(time: String, title: String, past: Bool, color calendarColor: RGBColor? = nil) -> NSAttributedString {
        let font = NSFont.menuFont(ofSize: 0)
        let color: NSColor = past ? .secondaryLabelColor : .labelColor
        let text = NSMutableAttributedString()
        if let calendarColor {
            let dot = NSTextAttachment()
            dot.image = MenuBarGlyph.dot(calendarColor)
            dot.bounds = NSRect(x: 0, y: 0.5, width: 9, height: 9)
            text.append(NSAttributedString(attachment: dot))
            text.append(NSAttributedString(string: "  ", attributes: [.font: font]))
        }
        text.append(NSAttributedString(string: time, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: font.pointSize, weight: .regular),
            .foregroundColor: past ? NSColor.tertiaryLabelColor : NSColor.secondaryLabelColor
        ]))
        text.append(NSAttributedString(string: "   " + title, attributes: [.font: font, .foregroundColor: color]))
        return text
    }
}
