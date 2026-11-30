#if DEBUG
import AppKit
import SwiftUI

/// Captures d'écran sans écran (développement uniquement) : chaque vue est rendue dans une
/// fenêtre hors écran puis enregistrée en PNG, en clair et en sombre.
///
///     "Soon.app/Contents/MacOS/Soon" --snapshots /chemin/du/dossier
///
/// Sert à vérifier l'interface quand l'écran est éteint ou verrouillé.
@MainActor
enum Snapshots {
    static func runIfRequested() -> Bool {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--snapshots"), index + 1 < arguments.count else { return false }
        let folder = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        render(to: folder)
        return true
    }

    /// Structure du menu de l'agenda avec les vrais évènements, titres masqués (longueur seule).
    private static func dumpAgenda(to url: URL) {
        let controller = AppController.shared
        controller.refresh()
        let menu = NSMenu()
        let context = AgendaContext(
            meetings: controller.filtered, now: Date(), formatter: controller.formatter, access: controller.calendarAccess,
            summary: controller.summaryText, showPast: true, showTomorrow: true, update: nil, showDiagnostics: true,
            join: { _ in }, openInCalendar: { _ in }, requestAccess: {}, openSettings: {}, copyDiagnostics: {},
            slotMinutes: controller.preferences.slotDurationMinutes, freeSlots: { controller.freeSlots() },
            copySlots: { _ in }, openAvailability: {})
        AgendaMenuBuilder.build(menu, context: context)
        var lines = ["Accès : \(controller.calendarAccess), réunions chargées : \(controller.meetings.count), filtrées : \(controller.filtered.count)"]
        func describe(_ menu: NSMenu, indent: String) {
            for item in menu.items {
                if item.isSeparatorItem { lines.append(indent + "──────"); continue }
                let raw = item.attributedTitle?.string ?? item.title
                let masked = raw.count > 14 && item.badge != nil ? String(raw.prefix(14)) + "[titre \(raw.count - 14) car.]" : raw
                var line = indent + (item.isAlternate ? "  ⌥ " : "") + masked
                if let badge = item.badge?.stringValue { line += "  [\(badge)]" }
                if !item.isEnabled { line += "  (inactif)" }
                lines.append(line)
                if let lazy = item.submenu as? LazyMenu { lazy.menuNeedsUpdate(lazy) }
                if let submenu = item.submenu { describe(submenu, indent: indent + "    ") }
            }
        }
        describe(menu, indent: "")
        // Évènements masqués par les filtres de cette app : raison, sans le titre (longueur seule).
        lines.append("")
        lines.append("Masqués par les filtres :")
        for meeting in controller.meetings {
            guard let reason = EventFilter.exclusion(of: meeting, settings: controller.preferences.filterSettings) else { continue }
            lines.append("- [titre \(meeting.title.count) car.] journée=\(meeting.isAllDay) plusieurs jours=\(meeting.showsAsAllDay && !meeting.isAllDay) dispo=\(meeting.availability) statut=\(meeting.participationStatus) → \(reason.rawValue)")
        }
        // Réunions sans lien : seulement les domaines des adresses trouvées (pour améliorer la détection).
        lines.append("")
        lines.append("Sans lien détecté :")
        for meeting in controller.filtered where meeting.link == nil {
            let text = [meeting.url?.absoluteString, meeting.location, meeting.notes].compactMap { $0 }.joined(separator: "\n")
            let hosts = Set(MeetingLinkDetector.candidates(in: text).compactMap { LinkUnwrapper.host(of: $0) }).sorted()
            lines.append("- notes \(meeting.notes?.count ?? 0) car., lieu \(meeting.location?.count ?? 0) car., participants \(meeting.attendeeCount), domaines : \(hosts.joined(separator: ", "))")
        }
        try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    private static func render(to folder: URL) {
        dumpAgenda(to: folder.appendingPathComponent("agenda.txt"))
        for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            NSApp.appearance = NSAppearance(named: appearance)
            for tab in SettingsTab.allCases {
                let state = SettingsState()
                state.tab = tab
                state.refresh()
                save(SettingsView(state: state), size: SettingsView.size, to: folder.appendingPathComponent("settings-\(tab.rawValue)-\(name).png"))
            }
            for page in OnboardingModel.Page.allCases {
                let model = OnboardingModel()
                model.go(to: page)
                // Animations coupées : la page est capturée dans son état final.
                OnboardingView.animatedBackground = false
                save(OnboardingView(model: model).transaction { $0.disablesAnimations = true },
                     size: OnboardingView.size, to: folder.appendingPathComponent("onboarding-\(page.rawValue)-\(name).png"),
                     wait: 1.5)
                save(pageAlone(page, model: model), size: CGSize(width: 860, height: 560),
                     to: folder.appendingPathComponent("page-\(page.rawValue)-\(name).png"))
            }
        }
        NSApp.appearance = NSAppearance(named: .darkAqua)
        let now = Date()
        let sample = Meeting(id: "a", eventIdentifier: nil, title: "Comité de pilotage sécurité", start: now.addingTimeInterval(58),
                             end: now.addingTimeInterval(1858), isAllDay: false, calendarID: "", calendarTitle: "",
                             calendarColor: RGBColor(red: 0.31, green: 0.48, blue: 0.94), participationStatus: .accepted,
                             attendeeCount: 6, availability: .busy, url: nil, location: nil, notes: nil, lastModified: nil,
                             link: MeetingLink(provider: .teams, webURL: URL(string: "https://teams.microsoft.com/")!, source: .notes))
        let other = Meeting(id: "b", eventIdentifier: nil, title: "Point fournisseur", start: sample.start, end: sample.end,
                            isAllDay: false, calendarID: "", calendarTitle: "", calendarColor: RGBColor(red: 0.95, green: 0.55, blue: 0.2),
                            participationStatus: .accepted, attendeeCount: 1, availability: .busy, url: nil, location: nil,
                            notes: nil, lastModified: nil, link: nil)
        let actions = AlertActions(join: { _ in }, snooze: { _ in }, dismiss: {})
        let single = AlertModel(group: AlertGroup(start: sample.start, meetings: [sample]), canSnooze: true, snoozeMinutes: 2)
        let double = AlertModel(group: AlertGroup(start: sample.start, meetings: [sample, other]), canSnooze: true, snoozeMinutes: 2)
        // Le verre ne se rend pas hors écran : la carte se vérifie à l'écran (Réglages › Alertes › Afficher une alerte d'essai).
        for (name, model) in [("alert-single", single), ("alert-double", double)] {
            for scheme in [ColorScheme.light, .dark] {
                save(AlertView(model: model, actions: actions)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .background { OnboardingWallpaper(animated: false) }
                        .environment(\.colorScheme, scheme),
                     size: CGSize(width: 640, height: 360),
                     to: folder.appendingPathComponent("\(name)-\(scheme == .dark ? "dark" : "light").png"))
            }
        }

        // Alerte après l'heure de début : « Commencée depuis 1:23 ».
        let lateStart = Date().addingTimeInterval(-83)
        let late = AlertModel(group: AlertGroup(start: lateStart, meetings: [sample]), canSnooze: true, snoozeMinutes: 2)
        save(AlertView(model: late, actions: actions).padding(20).background { OnboardingWallpaper(animated: false) },
             size: CGSize(width: 440, height: 240), to: folder.appendingPathComponent("alert-late.png"))

        // Titres à exclure (bas de Réglages › Calendriers, hors de la capture de la fenêtre).
        save(GlassGroup { ExcludedTitlesEditor(text: .constant("Lunch, Focus, OOO")) }.padding(20).frame(width: 540)
                .background { OnboardingWallpaper(animated: false) },
             size: CGSize(width: 540, height: 300), to: folder.appendingPathComponent("excluded-titles.png"))

        // Commande Homebrew de la carte de mise à jour (Réglages › À propos, version disponible).
        save(HomebrewCommand(command: AboutPane.homebrewUpgradeCommand).padding(20).frame(width: 480).background { OnboardingWallpaper(animated: false) },
             size: CGSize(width: 480, height: 80), to: folder.appendingPathComponent("homebrew-command.png"))

        for glyph in [StatusGlyph.upcoming, .empty, .live, .warning] {
            let image = MenuBarGlyph.image(glyph)
            let big = NSImage(size: NSSize(width: 144, height: 144), flipped: false) { rect in
                NSColor.white.setFill()
                rect.fill()
                image.draw(in: rect.insetBy(dx: 8, dy: 8))
                return true
            }
            write(big, to: folder.appendingPathComponent("glyph-\(glyph).png"))
        }
    }

    @ViewBuilder
    private static func pageAlone(_ page: OnboardingModel.Page, model: OnboardingModel) -> some View {
        OnboardingPageContent(page: page, model: model)
        .padding(20)
        .background { OnboardingWallpaper(animated: false) }
    }

    /// Fenêtre hors écran rendue en double résolution : captures nettes sur un écran Retina ou
    /// dans un document, même depuis un Mac à écran standard.
    private final class RetinaWindow: NSWindow {
        override var backingScaleFactor: CGFloat { 2 }
    }

    private static func save<V: View>(_ view: V, size: CGSize, to url: URL, wait: TimeInterval = 0.4) {
        let window = RetinaWindow(contentRect: NSRect(origin: NSPoint(x: -10_000, y: -10_000), size: size),
                                  styleMask: [.borderless], backing: .buffered, defer: false)
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        host.frame = NSRect(origin: .zero, size: size)
        window.contentView = host
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(wait))
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
        window.orderOut(nil)
    }

    private static func write(_ image: NSImage, to url: URL) {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return }
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
