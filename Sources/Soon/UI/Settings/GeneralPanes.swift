import AppKit
import SwiftUI

// Sections Général, Barre des menus et À propos. Chaque réglage s'enregistre aussitôt.

// MARK: - Général

struct GeneralPane: View {
    var state: SettingsState
    @ObservedObject private var preferences = Preferences.shared
    @State private var languageChanged = false

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: rowTile("power", TilePalette.gray), title: L10n.t("Open at login"),
                          detail: L10n.t("Soon waits in the menu bar and uses almost no energy.")) {
                Toggle("", isOn: Binding(get: { state.launchAtLogin }, set: { state.setLaunchAtLogin($0) }))
                    .toggleStyle(.switch).labelsHidden()
            }
            OnboardingRow(tile: rowTile("globe", TilePalette.teal), title: L10n.t("Interface language"),
                          detail: L10n.t("The new language applies after relaunching Soon.")) {
                Picker("", selection: Binding(
                    get: { preferences.interfaceLanguage },
                    set: { preferences.interfaceLanguage = $0; languageChanged = true }
                )) {
                    Text(L10n.t("System")).tag("system")
                    Text(verbatim: "English").tag("en")
                    Text(verbatim: "Français").tag("fr")
                }
                .labelsHidden().fixedSize()
            }
            OnboardingRow(tile: rowTile("play.rectangle.fill", TilePalette.indigo), title: L10n.t("Welcome tour"),
                          detail: L10n.t("Calendar access and the main settings, one page per feature, with demos."), divider: false) {
                Button(L10n.t("Show Again")) { AppController.shared.openOnboarding() }.buttonStyle(.glass)
            }
        }
        if languageChanged {
            HStack {
                Text(L10n.t("The new language applies after relaunching Soon.")).font(.callout)
                Spacer()
                Button(L10n.t("Relaunch")) { Self.relaunch() }.buttonStyle(.glassProminent)
            }
            .padding(12)
            .glassEffect(.regular, in: .rect(cornerRadius: 14))
        }
        CalendarAccessGroup(access: state.calendarAccess)
    }

    static func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }
}

/// État de l'accès à Calendrier, avec le bouton qui convient.
struct CalendarAccessGroup: View {
    let access: CalendarService.Access

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: rowTile("calendar", TilePalette.orange), title: L10n.t("Access to Calendar"),
                          detail: detail, divider: false) {
                switch access {
                case .granted:
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.green)
                        .accessibilityLabel(L10n.t("Allowed"))
                case .notDetermined:
                    Button(L10n.t("Allow Access")) { AppController.shared.requestCalendarAccess() }.buttonStyle(.glassProminent)
                case .denied:
                    Button(L10n.t("Open System Settings")) { AppController.openCalendarPrivacySettings() }.buttonStyle(.glass)
                }
            }
        }
    }

    private var detail: String {
        switch access {
        case .granted: return L10n.t("Soon reads your events to show the next meeting. They stay on this Mac.")
        case .notDetermined: return L10n.t("Soon needs it to show your next meeting.")
        case .denied: return L10n.t("Access was refused: allow Soon in Privacy & Security › Calendars.")
        }
    }
}

// MARK: - Barre des menus

struct MenuBarPane: View {
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        MenuBarPreview(settings: preferences.displaySettings)
        GlassGroup {
            OnboardingRow(tile: rowTile("textformat", TilePalette.blue), title: L10n.t("Display")) {
                Picker("", selection: $preferences.displayMode) {
                    ForEach(DisplayMode.allCases) { Text(Self.title(of: $0)).tag($0) }
                }
                .labelsHidden().fixedSize()
            }
            OnboardingRow(tile: rowTile("text.line.first.and.arrowtriangle.forward", TilePalette.teal), title: L10n.t("Title length"),
                          detail: L10n.f("%lld characters", Int64(preferences.titleLength))) {
                Slider(value: Binding(get: { Double(preferences.titleLength) }, set: { preferences.titleLength = Int($0.rounded()) }),
                       in: Double(Preferences.titleLengthRange.lowerBound)...Double(Preferences.titleLengthRange.upperBound), step: 1)
                    .frame(width: 160)
                    .accessibilityValue(L10n.f("%lld characters", Int64(preferences.titleLength)))
            }
            .disabled(preferences.displayMode != .countdownTitle)
            OnboardingRow(tile: rowTile("calendar", TilePalette.orange), title: L10n.t("Show icon"),
                          detail: L10n.t("Hidden only when a countdown or a time takes its place.")) {
                RowToggle(isOn: $preferences.showIcon)
            }
            .disabled(preferences.displayMode == .iconOnly)
            OnboardingRow(tile: rowTile("play.fill", TilePalette.green), title: L10n.t("During a meeting, show the time remaining"),
                          detail: L10n.t("Unless the next meeting starts within 5 minutes.")) {
                RowToggle(isOn: $preferences.showRemaining)
            }
            .disabled(preferences.displayMode == .iconOnly)
            OnboardingRow(tile: rowTile("binoculars.fill", TilePalette.purple), title: L10n.t("Show the countdown"),
                          detail: L10n.t("Only for today's meetings, when the next one is this close."), divider: false) {
                Picker("", selection: $preferences.lookaheadHours) {
                    ForEach(Preferences.lookaheadChoices, id: \.self) { hours in
                        Text(L10n.f("%lld h before", Int64(hours))).tag(hours)
                    }
                }
                .labelsHidden().fixedSize()
            }
        }
        PaneFootnote(text: L10n.t("By default, the menu bar never shows meeting titles: they stay out of screen sharing. Hover the icon to see the next meeting."))

        PaneSection(title: L10n.t("AGENDA MENU"))
        GlassGroup {
            OnboardingRow(tile: rowTile("clock.arrow.circlepath", TilePalette.gray), title: L10n.t("Show past meetings of today")) {
                RowToggle(isOn: $preferences.showPast)
            }
            OnboardingRow(tile: rowTile("sunrise.fill", TilePalette.orange), title: L10n.t("Show tomorrow in menu"), divider: false) {
                RowToggle(isOn: $preferences.showTomorrow)
            }
        }
        PaneFootnote(text: L10n.t("Click a meeting to join it. Hold ⌥ to open it in Calendar instead."))
    }

    static func title(of mode: DisplayMode) -> String {
        switch mode {
        case .countdown: return L10n.t("Countdown only")
        case .countdownTitle: return L10n.t("Countdown and title")
        case .iconOnly: return L10n.t("Icon only")
        case .startTime: return L10n.t("Start time")
        }
    }
}

/// Aperçu de l'élément de la barre des menus avec les réglages en cours : la prochaine réunion
/// réelle, ou une réunion d'exemple.
struct MenuBarPreview: View {
    let settings: StatusDisplaySettings

    var body: some View {
        let display = Self.display(settings: settings)
        HStack {
            Spacer()
            HStack(spacing: 5) {
                if display.showsGlyph {
                    Image(nsImage: MenuBarGlyph.image(display.glyph)).renderingMode(.template)
                }
                if let text = display.text {
                    Text(text).font(.system(size: 13).monospacedDigit())
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.quaternary, in: .rect(cornerRadius: 6))
            Text(Date.now.formatted(date: .omitted, time: .shortened)).font(.system(size: 13)).foregroundStyle(.secondary)
                .padding(.trailing, 14)
        }
        .frame(height: 44)
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("Preview: %@", display.text ?? display.accessibilityLabel))
    }

    static func display(settings: StatusDisplaySettings, now: Date = Date()) -> StatusDisplay {
        let controller = AppController.shared
        var meetings = controller.filtered
        if Scheduler.next(in: meetings, at: now) == nil && Scheduler.current(in: meetings, at: now) == nil {
            meetings = [Meeting(id: "preview", eventIdentifier: nil, title: L10n.t("Security steering committee"),
                                start: now.addingTimeInterval(12 * 60), end: now.addingTimeInterval(42 * 60), isAllDay: false,
                                calendarID: "", calendarTitle: "", calendarColor: .gray, participationStatus: .accepted,
                                attendeeCount: 5, availability: .busy, url: nil, location: nil, notes: nil, lastModified: nil,
                                link: nil)]
        }
        return StatusDisplayBuilder.build(meetings: meetings, now: now, settings: settings, hasCalendarAccess: true,
                                          formatter: controller.formatter)
    }
}

// MARK: - À propos (comme dans Recto)

struct AboutPane: View {
    @ObservedObject private var preferences = Preferences.shared
    private var updates = UpdateChecker.shared

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: StatusItemController.appIcon).resizable().frame(width: 96, height: 96)
                .shadow(color: .black.opacity(0.22), radius: 10, y: 8)
                .accessibilityHidden(true)
            Text(verbatim: "Soon").font(.system(size: 26, weight: .heavy))
            Text(L10n.f("Version %@", UpdateChecker.currentVersion)).foregroundStyle(.secondary).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 6)

        updateCard

        GlassGroup {
            OnboardingRow(tile: rowTile("arrow.down.circle.fill", TilePalette.blue), title: L10n.t("Check for updates automatically"),
                          detail: L10n.t("At launch, then at most once a day. Only the public list of releases is read on GitHub."),
                          divider: false) {
                RowToggle(isOn: $preferences.autoCheckUpdates)
            }
        }

        HStack(spacing: 10) {
            Button(L10n.t("Project on GitHub")) { NSWorkspace.shared.open(URL(string: "https://github.com/mguyard/Soon")!) }
            Button(L10n.t("Report a Problem")) { NSWorkspace.shared.open(URL(string: "https://github.com/mguyard/Soon/issues/new/choose")!) }
            Button(L10n.t("GPL-3.0 License")) { NSWorkspace.shared.open(URL(string: "https://github.com/mguyard/Soon/blob/main/LICENSE")!) }
        }
        .buttonStyle(.glass)
        .frame(maxWidth: .infinity)
    }

    /// Mise à jour par Homebrew : `brew update` d'abord, sinon Homebrew ne voit pas la nouvelle
    /// version (il lit sa copie locale du tap).
    static let homebrewUpgradeCommand = "brew update && brew upgrade soon"

    @ViewBuilder
    private var updateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            updateSummary
            if updates.available != nil && UpdateChecker.installedWithHomebrew {
                HomebrewCommand(command: Self.homebrewUpgradeCommand)
            }
        }
        .padding(16)
        .glassEffect(updates.available != nil ? .regular.tint(Color(rgb: 0x6B5CF6).opacity(0.25)) : .regular,
                     in: .rect(cornerRadius: 18))
    }

    @ViewBuilder
    private var updateSummary: some View {
        HStack(spacing: 14) {
            if let release = updates.available {
                AppTile(symbol: "arrow.down", colors: TilePalette.indigo, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.f("Soon %@ is available", release.version)).font(.headline)
                    Button(L10n.t("See What's New")) { NSWorkspace.shared.open(release.url) }
                        .buttonStyle(.link).font(.callout)
                }
                Spacer()
                if !UpdateChecker.installedWithHomebrew {
                    Button(L10n.t("Download")) { updates.openDownload() }.buttonStyle(.glassProminent)
                }
            } else {
                Image(systemName: updates.failed ? "wifi.exclamationmark" : "checkmark.circle.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.white, updates.failed ? AnyShapeStyle(Color.orange)
                                     : AnyShapeStyle(LinearGradient(colors: [Color(rgb: 0x4CD97B), Color(rgb: 0x0E9F9A)],
                                                                    startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(updates.failed ? L10n.t("Couldn't check for updates") : L10n.t("Soon is up to date")).font(.headline)
                    Text(lastCheckText).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if updates.isChecking {
                    ProgressView().controlSize(.small)
                } else {
                    Button(L10n.t("Check Now")) { Task { await updates.check() } }.buttonStyle(.glass)
                }
            }
        }
    }

    private var lastCheckText: String {
        guard let date = updates.lastCheck else { return L10n.t("Never checked") }
        return L10n.f("Last checked: %@", date.formatted(date: .abbreviated, time: .shortened))
    }
}

/// Commande Homebrew sur une ligne, avec un bouton qui la copie (une coche confirme la copie).
struct HomebrewCommand: View {
    let command: String
    @State private var copied = false

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: command)
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(command, forType: .string)
                withAnimation { copied = true }
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    withAnimation { copied = false }
                }
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 16)
            }
            .buttonStyle(.borderless)
            .help(copied ? L10n.t("Copied") : L10n.t("Copy the command"))
            .accessibilityLabel(L10n.t("Copy the command"))
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.quaternary, in: .rect(cornerRadius: 8))
    }
}
