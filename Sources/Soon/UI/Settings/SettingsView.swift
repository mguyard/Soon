import AppKit
import ServiceManagement
import SwiftUI

// Fenêtre de réglages : barre latérale façon Réglages Système (tuiles colorées) et contenu en
// groupes de verre, dans le style de Recto. Les sections sont dans les fichiers *Panes.swift.

enum SettingsTab: String, CaseIterable, Identifiable {
    case general, menuBar, calendars, availability, join, alerts, focus, intelligence, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return L10n.t("General")
        case .menuBar: return L10n.t("Menu Bar")
        case .calendars: return L10n.t("Calendars")
        case .availability: return L10n.t("Availability")
        case .join: return L10n.t("Join")
        case .alerts: return L10n.t("Alerts")
        case .focus: return L10n.t("Focus")
        case .intelligence: return L10n.t("Intelligence")
        case .about: return L10n.t("About")
        }
    }

    var subtitle: String {
        switch self {
        case .general: return L10n.t("Startup, language and welcome tour.")
        case .menuBar: return L10n.t("What shows next to the clock, and the agenda menu.")
        case .calendars: return L10n.t("Which calendars and events Soon uses.")
        case .availability: return L10n.t("Your working hours, for the available slots in the menu.")
        case .join: return L10n.t("How meetings open, and the keyboard shortcuts.")
        case .alerts: return L10n.t("The alert before a meeting.")
        case .focus: return L10n.t("Turn on a Focus during meetings, with your shortcuts.")
        case .intelligence: return L10n.t("Apple Intelligence and the daily summary, on this Mac.")
        case .about: return ""
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .menuBar: return "menubar.rectangle"
        case .calendars: return "calendar"
        case .availability: return "calendar.badge.clock"
        case .join: return "video.fill"
        case .alerts: return "bell.badge.fill"
        case .focus: return "moon.fill"
        case .intelligence: return "apple.intelligence"
        case .about: return "info.circle.fill"
        }
    }

    var colors: [Color] {
        switch self {
        case .general: return TilePalette.gray
        case .menuBar: return TilePalette.blue
        case .calendars: return TilePalette.orange
        case .availability: return TilePalette.teal
        case .join: return TilePalette.green
        case .alerts: return TilePalette.pink
        case .focus: return TilePalette.purple
        case .intelligence: return TilePalette.indigo
        case .about: return TilePalette.indigo
        }
    }

    @ViewBuilder
    func tile(size: CGFloat) -> some View {
        if self == .intelligence {
            AppleIntelligenceTile(size: size)
        } else {
            AppTile(symbol: symbol, colors: colors, size: size)
        }
    }
}

/// État de la fenêtre de réglages (section affichée, états système).
/// @Observable plutôt qu'ObservableObject : la sélection change pendant une mise à jour SwiftUI.
@MainActor
@Observable
final class SettingsState {
    var tab: SettingsTab = .general
    var launchAtLogin = SMAppService.mainApp.status == .enabled
    var aiAvailability = AppleIntelligence.availability
    var calendarAccess = AppController.shared.calendarAccess
    var calendars: [CalendarInfo] = []

    /// Ne publie que les valeurs qui ont changé.
    func refresh() {
        let launchAtLogin = SMAppService.mainApp.status == .enabled
        let aiAvailability = AppleIntelligence.availability
        let calendarAccess = AppController.shared.calendarAccess
        let calendars = AppController.shared.calendarService.calendars()
        if self.launchAtLogin != launchAtLogin { self.launchAtLogin = launchAtLogin }
        if self.aiAvailability != aiAvailability { self.aiAvailability = aiAvailability }
        if self.calendarAccess != calendarAccess { self.calendarAccess = calendarAccess }
        if self.calendars != calendars { self.calendars = calendars }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            Log.scheduler.error("Ouverture à la connexion : \(error.localizedDescription, privacy: .public)")
        }
        refresh()
    }
}

struct SettingsView: View {
    @Bindable var state: SettingsState

    static let size = CGSize(width: 860, height: 640)

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(state: state)
                .frame(width: 240)
            Divider().opacity(0.5)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if state.tab != .about {
                        HStack(spacing: 14) {
                            state.tab.tile(size: 48)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(state.tab.title).font(.system(size: 22, weight: .bold))
                                    .accessibilityAddTraits(.isHeader)
                                Text(state.tab.subtitle).font(.callout).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.bottom, 4)
                    }
                    pane
                }
                // Pas besoin d'occuper toute la largeur : les réglages restent groupés.
                .frame(maxWidth: 540, alignment: .leading)
                .padding(.horizontal, 32)
                .padding(.top, 44)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .id(state.tab)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background { OnboardingWallpaper(animated: false) }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var pane: some View {
        switch state.tab {
        case .general: GeneralPane(state: state)
        case .menuBar: MenuBarPane()
        case .calendars: CalendarsPane(state: state)
        case .availability: AvailabilityPane()
        case .join: JoinPane()
        case .alerts: AlertsPane(state: state)
        case .focus: FocusPane()
        case .intelligence: IntelligencePane(state: state)
        case .about: AboutPane()
        }
    }
}

// MARK: - Barre latérale

private struct SettingsSidebar: View {
    @Bindable var state: SettingsState
    private var updates = UpdateChecker.shared

    init(state: SettingsState) { self.state = state }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                Image(nsImage: StatusItemController.appIcon).resizable().frame(width: 40, height: 40).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: StatusItemController.appName).font(.headline)
                    Text(L10n.f("Version %@", UpdateChecker.currentVersion)).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 14)

            ForEach(SettingsTab.allCases) { tab in
                if tab == .about { Spacer().frame(height: 12) }
                item(tab)
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 48)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.ultraThinMaterial.opacity(0.6))
    }

    private func item(_ tab: SettingsTab) -> some View {
        let selected = state.tab == tab
        return Button {
            state.tab = tab
        } label: {
            HStack(spacing: 10) {
                tab.tile(size: 24)
                Text(tab.title).font(.system(size: 13.5)).foregroundStyle(selected ? .white : .primary)
                Spacer(minLength: 4)
                if tab == .about, updates.available != nil {
                    Text(verbatim: "1")
                        .font(.caption2.weight(.bold)).foregroundStyle(.white)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(.red, in: .circle)
                        .accessibilityLabel(L10n.t("Update available"))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background {
                if selected { RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.accentColor) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Éléments communs des sections

/// Tuile des lignes de réglages.
func rowTile(_ symbol: String, _ colors: [Color]) -> AnyView {
    AnyView(AppTile(symbol: symbol, colors: colors, size: 30))
}

/// Texte d'explication sous un groupe.
struct PaneFootnote: View {
    let text: String
    var body: some View {
        Text(text).font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 6)
            .padding(.top, -10)
    }
}

/// Titre d'un groupe.
struct PaneSection: View {
    let title: String
    var body: some View {
        Text(title).font(.caption.weight(.bold)).foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.bottom, -12)
    }
}

/// Interrupteur à droite d'une ligne.
struct RowToggle: View {
    @Binding var isOn: Bool
    var body: some View {
        Toggle("", isOn: $isOn).toggleStyle(.switch).labelsHidden()
    }
}

// MARK: - Enregistrement d'un raccourci (repris de Recto)

struct ShortcutRecorder: View {
    let action: HotKeyAction
    @ObservedObject var preferences = Preferences.shared
    @State var recording = false
    @State var monitor: Any? = nil

    var body: some View {
        HStack(spacing: 6) {
            Button {
                recording ? stop() : start()
            } label: {
                Text(recording ? L10n.t("Type the shortcut…") : (preferences.shortcut(for: action)?.display ?? L10n.t("None")))
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .frame(minWidth: 110)
            }
            .buttonStyle(.glass)
            if !recording && preferences.shortcut(for: action) != nil {
                Button {
                    preferences.shortcuts[action.rawValue] = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .help(L10n.t("Clear"))
                .accessibilityLabel(L10n.t("Clear"))
            }
            if !recording, let original = action.defaultShortcut, preferences.shortcut(for: action) != original {
                Button {
                    preferences.shortcuts[action.rawValue] = original
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .help(L10n.t("Restore default"))
                .accessibilityLabel(L10n.t("Restore default"))
            }
        }
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        HotKeyCenter.shared.unregisterAll()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // Échap
                stop()
                return nil
            }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            guard !flags.intersection([.command, .control, .option]).isEmpty else {
                NSSound.beep()
                return nil
            }
            preferences.shortcuts[action.rawValue] = Shortcut(
                keyCode: UInt32(event.keyCode),
                modifiers: HotKeyCenter.carbonModifiers(from: flags),
                display: HotKeyCenter.display(for: event)
            )
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording {
            recording = false
            // Réactive tous les raccourcis (y compris si rien n'a changé).
            (NSApp.delegate as? AppDelegate)?.registerHotKeys()
        }
    }
}

// MARK: - Fenêtre

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let state = SettingsState()
    var onClose: (() -> Void)?

    override init() {
        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: SettingsView.size),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        super.init()
        window.title = L10n.t("Soon Settings")
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.toolbarStyle = .preference
        window.titleVisibility = .hidden
        let hosting = NSHostingView(rootView: SettingsView(state: state))
        hosting.sizingOptions = []
        window.contentView = hosting
        window.center()
        window.delegate = self
    }

    func show(tab: SettingsTab) {
        state.tab = tab
        state.refresh()
        UpdateChecker.shared.checkIfDue()
        AppController.shared.bringToFront(window)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        // Au retour des Réglages Système, l'accès à Calendrier a pu changer.
        // Reporté au tour suivant : la fenêtre peut devenir active pendant un rendu SwiftUI.
        DispatchQueue.main.async { [weak self] in
            if self?.state.calendarAccess != AppController.shared.calendarAccess { AppController.shared.refresh() }
            self?.state.refresh()
        }
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
        AppController.shared.windowDidClose()
    }
}
