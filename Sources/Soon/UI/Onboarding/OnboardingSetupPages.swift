import SwiftUI

// Pages de réglages de la présentation : une par fonction, avec ses réglages essentiels à gauche
// et un aperçu à droite. Tout reste modifiable dans les réglages ; chaque choix est enregistré aussitôt.

// MARK: - 3. Barre des menus

struct MenuBarPage: View {
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppTile(symbol: "menubar.rectangle", colors: TilePalette.blue, size: 56) },
                       title: L10n.t("Next to the clock"),
                       lead: L10n.t("By default, only the time until your next meeting: never its title, so it stays out of screen sharing."))
            GlassGroup {
                OnboardingOption(symbol: "textformat", colors: TilePalette.blue, title: L10n.t("Display")) {
                    Picker("", selection: $preferences.displayMode) {
                        ForEach(DisplayMode.allCases) { Text(MenuBarPane.title(of: $0)).tag($0) }
                    }
                    .labelsHidden().fixedSize()
                }
                OnboardingOption(symbol: "play.fill", colors: TilePalette.green, title: L10n.t("During a meeting, show the time remaining")) {
                    RowToggle(isOn: $preferences.showRemaining)
                }
                .disabled(preferences.displayMode == .iconOnly)
                OnboardingOption(symbol: "binoculars.fill", colors: TilePalette.purple, title: L10n.t("Show the countdown"),
                              detail: L10n.t("Only for today's meetings, when the next one is this close."), divider: false) {
                    Picker("", selection: $preferences.lookaheadHours) {
                        ForEach(Preferences.lookaheadChoices, id: \.self) { hours in
                            Text(L10n.f("%lld h before", Int64(hours))).tag(hours)
                        }
                    }
                    .labelsHidden().fixedSize()
                }
            }
        } right: {
            AgendaClickDemo(display: MenuBarPreview.display(settings: preferences.displaySettings))
            GlyphLegend()
        }
    }
}

/// Ce que dit l'icône de la barre des menus (page 3).
private struct GlyphLegend: View {
    private let entries: [(StatusGlyph, String)] = [
        (.upcoming, L10n.t("A meeting is coming")),
        (.empty, L10n.t("No more meetings today")),
        (.live, L10n.t("Meeting in progress: time remaining")),
        (.warning, L10n.t("Calendar access is missing"))
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(L10n.t("The icon").uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary).tracking(0.6)
            ForEach(entries, id: \.0) { glyph, meaning in
                HStack(spacing: 10) {
                    // Sans le marteau de Soon Dev : la légende montre l'icône de la version installée.
                    Image(nsImage: MenuBarGlyph.image(glyph, devBadge: false)).renderingMode(.template)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    Text(meaning).font(.callout)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
    }
}

// MARK: - 4. Rejoindre

struct JoinPage: View {
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppTile(symbol: "video.fill", colors: TilePalette.green, size: 56) },
                       title: L10n.t("Join in one keystroke"),
                       lead: L10n.t("Soon finds the link in the invitation (Teams, Zoom, Meet, Webex…) and opens it, from any app."))
            GlassGroup {
                OnboardingOption(symbol: "keyboard.fill", colors: TilePalette.green, title: HotKeyAction.join.title) {
                    ShortcutRecorder(action: .join)
                }
                OnboardingOption(symbol: "app.badge.fill", colors: TilePalette.blue, title: L10n.t("Open in the native app when available"),
                              detail: L10n.t("Teams, Zoom and Webex open in their app if it is installed."), divider: false) {
                    RowToggle(isOn: $preferences.openInNativeApp)
                }
            }
        } right: {
            if let shortcut = preferences.shortcut(for: .join) {
                JoinDemo(shortcut: shortcut.display)
            }
            OnboardingNotice(symbol: "info.circle.fill",
                             text: L10n.t("The next meeting if it starts within 5 minutes, otherwise the current one. Without a link, Soon opens the event in Calendar."))
        }
    }
}

// MARK: - 5. Alerte

struct AlertsPage: View {
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppTile(symbol: "bell.badge.fill", colors: TilePalette.pink, size: 56) },
                       title: L10n.t("Never miss the start"),
                       lead: L10n.t("Just before a meeting, a card shows in the corner of the screen, even above a presentation. It never takes the keyboard."))
            GlassGroup {
                OnboardingOption(symbol: "bell.badge.fill", colors: TilePalette.pink, title: L10n.t("Alert before meetings")) {
                    RowToggle(isOn: $preferences.alertsEnabled)
                }
                OnboardingOption(symbol: "timer", colors: TilePalette.orange, title: L10n.t("Show the alert")) {
                    Picker("", selection: $preferences.alertLeadMinutes) {
                        Text(L10n.t("At start time")).tag(0)
                        ForEach(1...10, id: \.self) { minutes in
                            Text(L10n.f("%lld min before", Int64(minutes))).tag(minutes)
                        }
                    }
                    .labelsHidden().fixedSize()
                }
                .disabled(!preferences.alertsEnabled)
                OnboardingOption(symbol: "rectangle.on.rectangle.slash", colors: TilePalette.gray, title: L10n.t("Hide the alert from screen sharing"),
                              detail: L10n.t("You see it; people watching your screen don't."), divider: false) {
                    RowToggle(isOn: $preferences.alertHiddenFromScreenSharing)
                }
                .disabled(!preferences.alertsEnabled)
            }
        } right: {
            // La vraie carte, réduite, qui arrive puis qu'on rejoint.
            AlertDemo(makeModel: { Self.sample })
            Button(L10n.t("Show a Test Alert")) { AppController.shared.showTestAlert() }
                .buttonStyle(.glass)
                .disabled(!preferences.alertsEnabled)
        }
    }

    /// Réunion fictive de l'aperçu.
    static var sample: AlertModel {
        let start = Date().addingTimeInterval(60)
        let meeting = Meeting(id: "onboarding", eventIdentifier: nil, title: L10n.t("Weekly team sync"), start: start,
                              end: start.addingTimeInterval(30 * 60), isAllDay: false, calendarID: "", calendarTitle: "",
                              calendarColor: RGBColor(red: 0.35, green: 0.66, blue: 1), participationStatus: .accepted,
                              attendeeCount: 6, availability: .busy, url: nil, location: nil, notes: nil, lastModified: nil,
                              link: MeetingLink(provider: .teams, webURL: URL(string: "https://teams.microsoft.com/")!, source: .notes))
        return AlertModel(group: AlertGroup(start: start, meetings: [meeting]), canSnooze: true, snoozeMinutes: Preferences.shared.snoozeMinutes)
    }
}

// MARK: - 6. Disponibilités

struct AvailabilityPage: View {
    var model: OnboardingModel
    @ObservedObject private var preferences = Preferences.shared
    private let formatter = CountdownFormatter()

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppTile(symbol: "calendar.badge.clock", colors: TilePalette.teal, size: 56) },
                       title: L10n.t("When are you free?"),
                       lead: L10n.t("From the menu, Soon copies your next three free slots, ready to paste in a message."))
            // Les deux groupes : le premier sous l'en-tête, le second aligné en bas sur le bloc de droite.
            VStack(spacing: 0) {
                GlassGroup {
                    OnboardingOption(symbol: "calendar", colors: TilePalette.orange, title: L10n.t("Working days")) {
                        WorkdayPicker(workdays: $preferences.workdays, size: 20)
                    }
                    OnboardingOption(symbol: "briefcase.fill", colors: TilePalette.brown, title: L10n.t("Working hours")) {
                        timeRange($preferences.workStartMinutes, $preferences.workEndMinutes)
                    }
                    OnboardingOption(symbol: "fork.knife", colors: TilePalette.green, title: L10n.t("Lunch break"), divider: false) {
                        HStack(spacing: 8) {
                            if preferences.lunchEnabled { timeRange($preferences.lunchStartMinutes, $preferences.lunchEndMinutes) }
                            RowToggle(isOn: $preferences.lunchEnabled)
                        }
                    }
                }
                Spacer(minLength: 14)
                GlassGroup {
                    OnboardingOption(symbol: "hourglass", colors: TilePalette.teal, title: L10n.t("Meeting length")) {
                        Picker("", selection: $preferences.slotDurationMinutes) {
                            ForEach(Preferences.slotDurationChoices, id: \.self) { minutes in
                                Text(formatter.duration(minutes: minutes)).tag(minutes)
                            }
                        }
                        .labelsHidden().fixedSize()
                    }
                    OnboardingOption(symbol: "arrow.left.and.right", colors: TilePalette.blue, title: L10n.t("Free time around events")) {
                        Picker("", selection: $preferences.slotBufferMinutes) {
                            ForEach(Preferences.slotBufferChoices, id: \.self) { minutes in
                                Text(minutes == 0 ? L10n.t("None") : formatter.duration(minutes: minutes)).tag(minutes)
                            }
                        }
                        .labelsHidden().fixedSize()
                    }
                    OnboardingOption(symbol: "timer", colors: TilePalette.pink, title: L10n.t("Earliest start")) {
                        Picker("", selection: $preferences.slotNoticeMinutes) {
                            ForEach(Preferences.slotNoticeChoices, id: \.self) { minutes in
                                Text(AvailabilityPane.noticeLabel(minutes)).tag(minutes)
                            }
                        }
                        .labelsHidden().fixedSize()
                    }
                    OnboardingOption(symbol: "calendar.day.timeline.left", colors: TilePalette.purple, title: L10n.t("Spread the slots"),
                                  divider: false) {
                        AvailabilityPane.spreadPicker($preferences.slotSpread)
                    }
                }
            }
            .frame(maxHeight: .infinity)
        } right: {
            SlotsDemo(display: MenuBarPreview.display(settings: preferences.displaySettings), slots: previewSlots)
            OnboardingNotice(symbol: "info.circle.fill",
                             text: L10n.t("Click a slot in the menu to copy it. The preview follows your choices."))
        }
    }

    /// Les vrais créneaux si Calendrier est accessible ; recalculés à chaque changement de réglage
    /// (la vue observe les préférences).
    private var previewSlots: [DateInterval] {
        model.access == .granted ? AppController.shared.freeSlots() : Self.sampleSlots
    }

    /// Sans accès à Calendrier : trois créneaux fictifs, demain et après-demain.
    private static var sampleSlots: [DateInterval] {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) ?? Date()
        func slot(_ dayOffset: Int, _ hour: Int) -> DateInterval {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: tomorrow) ?? tomorrow
            let start = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
            return DateInterval(start: start, duration: 3600)
        }
        return [slot(0, 10), slot(0, 14), slot(1, 9)]
    }

    private func timeRange(_ start: Binding<Int>, _ end: Binding<Int>) -> some View {
        HStack(spacing: 4) {
            TimeOfDayPicker(minutes: start)
            Text(verbatim: "–").accessibilityHidden(true)
            TimeOfDayPicker(minutes: end)
        }
    }
}

// MARK: - 7. Concentration et Intelligence

struct ExtrasPage: View {
    var model: OnboardingModel
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppleIntelligenceTile(size: 56) },
                       title: L10n.t("A few extras"),
                       lead: L10n.t("Optional, and all on this Mac. You can turn them on later in the settings."))
            GlassGroup {
                OnboardingOption(symbol: "moon.fill", colors: TilePalette.purple, title: L10n.t("Focus during meetings"),
                              detail: L10n.t("Runs two shortcuts of yours; choose them in Settings › Focus.")) {
                    RowToggle(isOn: $preferences.focusEnabled)
                }
                OnboardingOption(symbol: "link", colors: TilePalette.blue, title: L10n.t("Find meeting links when detection fails"),
                              detail: model.aiAvailability.isAvailable ? L10n.t("With Apple Intelligence, on this Mac.") : aiReason) {
                    RowToggle(isOn: $preferences.aiLinksEnabled)
                }
                .disabled(!model.aiAvailability.isAvailable)
                OnboardingOption(symbol: "chart.bar.fill", colors: TilePalette.orange, title: L10n.t("Show daily summary"),
                              detail: L10n.t("At the top of the menu and in the icon's tooltip."), divider: false) {
                    RowToggle(isOn: $preferences.showSummary)
                }
            }
        } right: {
            Spacer()
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("Daily summary").uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                Text(verbatim: AppController.shared.summaryText ?? L10n.t("6 meetings · 4 h 30 · 3 in a row 10:00–13:00 · free 15:00–16:00"))
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: .rect(cornerRadius: 12))
            .opacity(preferences.showSummary ? 1 : 0.4)
            OnboardingNotice(symbol: "lock.shield.fill",
                             text: L10n.t("Apple Intelligence only reads the invitation's text, on this Mac. A link it proposes is kept only if it appears word for word in the invitation."))
            Spacer()
        }
    }

    private var aiReason: String {
        if case .unavailable(let reason) = model.aiAvailability { return reason }
        return ""
    }
}

// MARK: - 8. Prêt

struct ReadyPage: View {
    var model: OnboardingModel
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { SoonIcon() }, title: L10n.t("Soon is ready"),
                       lead: L10n.t("It lives in the menu bar. Everything you chose here is in Soon's settings."))
            GlassGroup {
                OnboardingOption(symbol: "power", colors: TilePalette.gray, title: L10n.t("Open at login")) {
                    Toggle("", isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                        .toggleStyle(.switch).labelsHidden()
                }
                OnboardingOption(symbol: "arrow.down.circle.fill", colors: TilePalette.indigo, title: L10n.t("Check for updates automatically"),
                              divider: false) {
                    RowToggle(isOn: $preferences.autoCheckUpdates)
                }
            }
        } right: {
            Spacer()
            MenuBarSample(display: MenuBarPreview.display(settings: preferences.displaySettings))
            VStack(alignment: .leading, spacing: 10) {
                if let shortcut = preferences.shortcut(for: .join) {
                    reminder(AnyView(KeyCaps(display: shortcut.display)), L10n.t("joins the next meeting"))
                }
                reminder(AnyView(Image(systemName: "cursorarrow.click").font(.title3)), L10n.t("on the icon: today's agenda and your free slots"))
                reminder(AnyView(KeyCaps(display: "⌘,")), L10n.t("in the menu: Soon's settings"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
        }
    }

    private func reminder(_ key: AnyView, _ text: String) -> some View {
        HStack(spacing: 10) {
            key.frame(width: 120, alignment: .leading)
            Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
