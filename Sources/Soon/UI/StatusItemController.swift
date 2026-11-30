import AppKit
import SwiftUI

/// Élément de la barre des menus : icône et décompte, menu de l'agenda reconstruit à chaque
/// ouverture (jamais tenu à jour en arrière-plan).
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private var lastDisplay: StatusDisplay?
    private var hud: NSPopover?
    private var hudTask: Task<Void, Never>?

    /// Construit le menu au moment où il s'ouvre.
    var buildMenu: (NSMenu) -> Void = { _ in }

    /// « Soon », ou « Soon Dev » pour la version lancée depuis Xcode (Info.plist).
    static let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Soon"
    /// Icône de l'app. `NSApp.applicationIconImage` rend une icône générique pour une icône
    /// Icon Composer (.icon) ; les services d'icônes du système rendent la vraie.
    static var appIcon: NSImage { NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath) }

    /// Chiffres à chasse fixe : la largeur ne bouge pas quand les minutes défilent.
    private static var titleFont: NSFont {
        NSFont.monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
    }

    override init() {
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        item.button?.imagePosition = .imageLeading
        apply(StatusDisplay(glyph: .empty, showsGlyph: true, text: nil, tooltip: Self.appName, accessibilityLabel: Self.appName))
    }

    func apply(_ display: StatusDisplay) {
        guard display != lastDisplay, let button = item.button else { return }
        lastDisplay = display
        button.image = display.showsGlyph ? MenuBarGlyph.image(display.glyph) : nil
        if let text = display.text {
            button.attributedTitle = NSAttributedString(string: text, attributes: [.font: Self.titleFont])
            button.imagePosition = display.showsGlyph ? .imageLeading : .noImage
        } else {
            button.attributedTitle = NSAttributedString(string: "")
            button.imagePosition = .imageOnly
        }
        button.toolTip = display.tooltip
        button.setAccessibilityLabel(display.accessibilityLabel)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        buildMenu(menu)
    }

    /// Ouvre le menu (raccourci « Ouvrir le menu de Soon »).
    func openMenu() {
        item.button?.performClick(nil)
    }

    // MARK: - Bulle passagère

    /// Petite bulle sous l'icône (« Aucune réunion à rejoindre »), fermée au bout de 2 s.
    func showHUD(_ message: String, symbol: String = "calendar.badge.exclamationmark") {
        guard let button = item.button else { return }
        hudTask?.cancel()
        hud?.performClose(nil)
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let controller = NSHostingController(rootView: HUDBubble(message: message, symbol: symbol))
        controller.sizingOptions = [.preferredContentSize]
        popover.contentViewController = controller
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSAccessibility.post(element: button, notification: .announcementRequested,
                             userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        hud = popover
        hudTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            popover.performClose(nil)
            if self?.hud === popover { self?.hud = nil }
        }
    }
}

private struct HUDBubble: View {
    let message: String
    let symbol: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text(message).font(.system(size: 13, weight: .medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
