import AppKit
import SwiftUI

// Sections Rejoindre, Concentration et Intelligence.

// MARK: - Rejoindre

struct JoinPane: View {
    @ObservedObject private var preferences = Preferences.shared
    @State private var browsers: [BrowserInfo] = []

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: rowTile("app.badge.fill", TilePalette.green), title: L10n.t("Open in the native app when available"),
                          detail: L10n.t("Teams, Zoom and Webex open in their app if it is installed.")) {
                RowToggle(isOn: $preferences.openInNativeApp)
            }
            OnboardingRow(tile: rowTile("safari.fill", TilePalette.blue), title: L10n.t("Open web meetings in"), divider: false) {
                Picker("", selection: $preferences.browserBundleID) {
                    Text(L10n.t("Default browser")).tag("")
                    ForEach(browsers) { Text(verbatim: $0.name).tag($0.id) }
                }
                .labelsHidden().fixedSize()
            }
        }
        PaneFootnote(text: L10n.t("Without a link, Soon opens the event in Calendar."))

        PaneSection(title: L10n.t("KEYBOARD SHORTCUTS"))
        GlassGroup {
            OnboardingRow(tile: rowTile("video.badge.checkmark", TilePalette.green), title: HotKeyAction.join.title,
                          detail: L10n.t("The next meeting if it starts within 5 minutes, otherwise the current one.")) {
                ShortcutRecorder(action: .join)
            }
            OnboardingRow(tile: rowTile("menubar.arrow.down.rectangle", TilePalette.blue), title: HotKeyAction.openMenu.title) {
                ShortcutRecorder(action: .openMenu)
            }
            OnboardingRow(tile: rowTile("calendar.badge.clock", TilePalette.teal), title: HotKeyAction.copySlots.title,
                          detail: L10n.t("Copies them, ready to paste in a message."), divider: false) {
                ShortcutRecorder(action: .copySlots)
            }
        }
        PaneFootnote(text: L10n.t("Click a shortcut, then type the new combination. Esc cancels."))
            .onAppear { browsers = MeetingJoiner.browsers() }
    }
}

// MARK: - Concentration

struct FocusPane: View {
    @ObservedObject private var preferences = Preferences.shared
    @ObservedObject private var controller = AppController.shared
    @State private var shortcuts: [String] = []
    @State private var loading = false
    @State private var showHelp = false

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: rowTile("moon.fill", TilePalette.purple), title: L10n.t("Run shortcuts at the start and end of meetings"),
                          detail: L10n.t("macOS doesn't let apps switch Focus directly: Soon runs two shortcuts of yours instead."),
                          divider: false) {
                RowToggle(isOn: $preferences.focusEnabled)
            }
        }
        Group {
            GlassGroup {
                OnboardingRow(tile: rowTile("play.circle.fill", TilePalette.green), title: L10n.t("At meeting start")) {
                    shortcutPicker($preferences.focusStartShortcut)
                }
                OnboardingRow(tile: rowTile("stop.circle.fill", TilePalette.pink), title: L10n.t("At meeting end"),
                              detail: L10n.t("Not between meetings that follow each other within 2 minutes.")) {
                    shortcutPicker($preferences.focusEndShortcut)
                }
                OnboardingRow(tile: rowTile("video.fill", TilePalette.teal), title: L10n.t("Only for meetings with a video link"),
                              divider: false) {
                    RowToggle(isOn: $preferences.focusOnlyWithVideoLink)
                }
            }
            HStack(spacing: 10) {
                Button(L10n.t("How to Create These Shortcuts")) { showHelp = true }.buttonStyle(.glass)
                Spacer()
                if loading { ProgressView().controlSize(.small) }
                Button(L10n.t("Refresh List")) { reload() }.buttonStyle(.glass)
            }
        }
        .disabled(!preferences.focusEnabled)

        if let error = controller.focusError {
            OnboardingNotice(symbol: "exclamationmark.triangle.fill", text: error, tint: .orange)
                .onTapGesture { controller.focusError = nil }
        }
        PaneFootnote(text: L10n.t("Focus follows the meeting times, even if you dismiss the alert or don't join."))
            .onAppear { reload() }
            .sheet(isPresented: $showHelp) { FocusHelpSheet { showHelp = false } }
    }

    private func shortcutPicker(_ selection: Binding<String>) -> some View {
        Picker("", selection: selection) {
            Text(L10n.t("None")).tag("")
            ForEach(shortcuts, id: \.self) { Text(verbatim: $0).tag($0) }
            // Raccourci choisi puis renommé ou supprimé : il reste affiché.
            if !selection.wrappedValue.isEmpty && !shortcuts.contains(selection.wrappedValue) {
                Text(verbatim: selection.wrappedValue).tag(selection.wrappedValue)
            }
        }
        .labelsHidden().frame(maxWidth: 200)
    }

    private func reload() {
        loading = true
        Task {
            let list = await FocusAutomation.listShortcuts()
            shortcuts = list
            loading = false
        }
    }
}

private struct FocusHelpSheet: View {
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.t("Create the two shortcuts")).font(.title2.weight(.bold))
            VStack(alignment: .leading, spacing: 10) {
                step(1, L10n.t("Open the Shortcuts app and create a new shortcut named, for example, \u{201C}Meeting Focus On\u{201D}."))
                step(2, L10n.t("Add the \u{201C}Set Focus\u{201D} action: Do Not Disturb (or another Focus), turned on until turned off."))
                step(3, L10n.t("Create a second shortcut, \u{201C}Meeting Focus Off\u{201D}, with \u{201C}Set Focus\u{201D} turned off."))
                step(4, L10n.t("Back in Soon, click Refresh List, then choose each shortcut."))
            }
            HStack {
                Button(L10n.t("Open Shortcuts")) {
                    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.shortcuts") {
                        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
                    }
                }
                .buttonStyle(.glass)
                Spacer()
                Button(L10n.t("Done"), action: close).buttonStyle(.glassProminent).keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(verbatim: "\(number)").font(.callout.weight(.bold)).foregroundStyle(.white)
                .frame(width: 22, height: 22).background(Color.accentColor, in: .circle)
                .accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Intelligence

struct IntelligencePane: View {
    var state: SettingsState
    @ObservedObject private var preferences = Preferences.shared

    private var available: Bool { state.aiAvailability.isAvailable }

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: AnyView(AppleIntelligenceTile(size: 30)), title: L10n.t("Apple Intelligence"),
                          detail: availabilityText, divider: false) {
                Image(systemName: available ? "checkmark.circle.fill" : "minus.circle.fill")
                    .font(.title2).foregroundStyle(available ? .green : .secondary)
                    .accessibilityLabel(available ? L10n.t("Available") : L10n.t("Unavailable"))
            }
        }
        if available {
            GlassGroup {
                OnboardingRow(tile: rowTile("link", TilePalette.blue), title: L10n.t("Find meeting links when detection fails"),
                              detail: L10n.t("Only the invitation's text is read, on this Mac. A link the model proposes is kept only if it appears word for word in the invitation."),
                              divider: false) {
                    RowToggle(isOn: $preferences.aiLinksEnabled)
                }
            }
            PaneFootnote(text: L10n.t("In the menu, ✦ next to the service marks a link found by Apple Intelligence."))
        }

        PaneSection(title: L10n.t("DAILY SUMMARY"))
        GlassGroup {
            OnboardingRow(tile: rowTile("chart.bar.fill", TilePalette.orange), title: L10n.t("Show daily summary"),
                          detail: L10n.t("Number of meetings, time in meetings, longest run, largest free slot. At the top of the menu and in the icon's tooltip.")) {
                RowToggle(isOn: $preferences.showSummary)
            }
            OnboardingRow(tile: rowTile("text.bubble.fill", TilePalette.purple), title: L10n.t("Natural-language summary"),
                          detail: L10n.t("One sentence written by Apple Intelligence from the numbers only, never from the meetings' contents."),
                          divider: false) {
                RowToggle(isOn: $preferences.naturalSummary)
            }
            .disabled(!available || !preferences.showSummary)
        }
        PaneFootnote(text: L10n.t("The largest free slot follows your working hours (Settings › Availability)."))
    }

    private var availabilityText: String {
        switch state.aiAvailability {
        case .available: return L10n.t("Available on this Mac. Everything stays on the device.")
        case .unavailable(let reason): return reason + " " + L10n.t("Soon works without it.")
        }
    }
}
