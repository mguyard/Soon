import SwiftUI

// Sections Calendriers (choix des calendriers et filtres) et Alertes.

/// Comptes et leurs calendriers, dans l'ordre d'affichage.
func groupedByAccount(_ calendars: [CalendarInfo]) -> [(account: String, calendars: [CalendarInfo])] {
    var order: [String] = []
    var groups: [String: [CalendarInfo]] = [:]
    for calendar in calendars {
        let key = calendar.accountTitle.isEmpty ? L10n.t("Other") : calendar.accountTitle
        if groups[key] == nil { order.append(key) }
        groups[key, default: []].append(calendar)
    }
    return order.map { ($0, groups[$0] ?? []) }
}

/// Pastille de couleur d'un calendrier.
struct CalendarDot: View {
    let color: RGBColor
    var body: some View {
        Circle()
            .fill(Color(.sRGB, red: color.red, green: color.green, blue: color.blue))
            .frame(width: 12, height: 12)
            .padding(9)
            .accessibilityHidden(true)
    }
}

// MARK: - Calendriers

struct CalendarsPane: View {
    var state: SettingsState
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        if state.calendarAccess != .granted {
            CalendarAccessGroup(access: state.calendarAccess)
        } else {
            ForEach(groupedByAccount(state.calendars), id: \.account) { group in
                PaneSection(title: group.account.uppercased())
                GlassGroup {
                    ForEach(group.calendars) { calendar in
                        OnboardingRow(tile: AnyView(CalendarDot(color: calendar.color)), title: calendar.title,
                                      divider: calendar.id != group.calendars.last?.id) {
                            Toggle("", isOn: Binding(
                                get: { !preferences.disabledCalendarIDs.contains(calendar.id) },
                                set: { preferences.setCalendar(calendar.id, enabled: $0) }
                            ))
                            .toggleStyle(.switch).labelsHidden()
                            .accessibilityLabel(calendar.title)
                        }
                    }
                }
            }
            GlassGroup {
                OnboardingRow(tile: rowTile("plus.circle.fill", TilePalette.green), title: L10n.t("Enable new calendars automatically"),
                              detail: L10n.t("A calendar added later in Calendar is used right away."), divider: false) {
                    RowToggle(isOn: $preferences.autoEnableNewCalendars)
                }
            }
        }

        PaneSection(title: L10n.t("EVENTS TO HIDE"))
        GlassGroup {
            OnboardingRow(tile: rowTile("sun.max.fill", TilePalette.orange), title: L10n.t("All-day events")) {
                RowToggle(isOn: $preferences.hideAllDay)
            }
            OnboardingRow(tile: rowTile("xmark.circle.fill", TilePalette.pink), title: L10n.t("Declined events")) {
                RowToggle(isOn: $preferences.hideDeclined)
            }
            OnboardingRow(tile: rowTile("envelope.badge.fill", TilePalette.blue), title: L10n.t("Events I haven't answered")) {
                RowToggle(isOn: $preferences.hidePending)
            }
            OnboardingRow(tile: rowTile("questionmark.circle.fill", TilePalette.purple), title: L10n.t("Tentative events")) {
                RowToggle(isOn: $preferences.hideTentative)
            }
            OnboardingRow(tile: rowTile("circle.dashed", TilePalette.gray), title: L10n.t("Events marked \u{201C}Free\u{201D}")) {
                RowToggle(isOn: $preferences.hideFree)
            }
            OnboardingRow(tile: rowTile("person.fill", TilePalette.teal), title: L10n.t("Events without attendees"),
                          detail: L10n.t("Solo blocks and focus time.")) {
                RowToggle(isOn: $preferences.hideWithoutAttendees)
            }
            OnboardingRow(tile: rowTile("video.slash.fill", TilePalette.brown), title: L10n.t("Events without a video link"), divider: false) {
                RowToggle(isOn: $preferences.hideWithoutVideoLink)
            }
        }
        GlassGroup {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.t("Titles to exclude")).font(.system(size: 13.5, weight: .medium))
                TextField(L10n.t("Lunch, Focus, OOO"), text: $preferences.excludedKeywords)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel(L10n.t("Titles to exclude"))
            }
            .padding(.vertical, 12)
        }
        PaneFootnote(text: L10n.t("Separate words with commas. Case and accents don't matter. Hidden events are ignored everywhere: menu bar, agenda, alerts, Focus and shortcut."))
    }
}

// MARK: - Alertes

struct AlertsPane: View {
    var state: SettingsState
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        GlassGroup {
            OnboardingRow(tile: rowTile("bell.badge.fill", TilePalette.pink), title: L10n.t("Alert before meetings"),
                          detail: L10n.t("A notification-style card in the top-right corner, above every app, even in full screen. It stays until you answer."), divider: false) {
                RowToggle(isOn: $preferences.alertsEnabled)
            }
        }
        Group {
            GlassGroup {
                OnboardingRow(tile: rowTile("timer", TilePalette.orange), title: L10n.t("Show the alert")) {
                    Picker("", selection: $preferences.alertLeadMinutes) {
                        Text(L10n.t("At start time")).tag(0)
                        ForEach(1...10, id: \.self) { minutes in
                            Text(L10n.f("%lld min before", Int64(minutes))).tag(minutes)
                        }
                    }
                    .labelsHidden().fixedSize()
                }
                OnboardingRow(tile: rowTile("zzz", TilePalette.indigo), title: L10n.t("Snooze by default")) {
                    Picker("", selection: $preferences.snoozeMinutes) {
                        ForEach(AlertPlanner.snoozeChoices, id: \.self) { minutes in
                            Text(L10n.f("%lld min", Int64(minutes))).tag(minutes)
                        }
                    }
                    .labelsHidden().fixedSize()
                }
                OnboardingRow(tile: rowTile("display.2", TilePalette.blue), title: L10n.t("Screens")) {
                    Picker("", selection: $preferences.alertScreens) {
                        Text(L10n.t("All screens")).tag(AlertScreens.all)
                        Text(L10n.t("Main screen only")).tag(AlertScreens.main)
                    }
                    .labelsHidden().fixedSize()
                }
                OnboardingRow(tile: rowTile("speaker.wave.2.fill", TilePalette.green), title: L10n.t("Play the alert sound")) {
                    RowToggle(isOn: $preferences.alertSound)
                }
                OnboardingRow(tile: rowTile("video.fill", TilePalette.teal), title: L10n.t("Only for meetings with a video link")) {
                    RowToggle(isOn: $preferences.alertOnlyWithVideoLink)
                }
                OnboardingRow(tile: rowTile("rectangle.on.rectangle.slash", TilePalette.gray), title: L10n.t("Hide the alert from screen sharing"),
                              detail: L10n.t("You see it; people watching your screen don't."), divider: false) {
                    RowToggle(isOn: $preferences.alertHiddenFromScreenSharing)
                }
            }
            PaneFootnote(text: L10n.t("Some sharing apps capture the screen in a way that ignores this setting: check with yours before relying on it."))

            if state.calendarAccess == .granted && !state.calendars.isEmpty {
                PaneSection(title: L10n.t("ALERT FOR THESE CALENDARS"))
                GlassGroup {
                    ForEach(state.calendars.filter { !preferences.disabledCalendarIDs.contains($0.id) }) { calendar in
                        OnboardingRow(tile: AnyView(CalendarDot(color: calendar.color)), title: calendar.title,
                                      detail: calendar.accountTitle.isEmpty ? nil : calendar.accountTitle) {
                            Toggle("", isOn: Binding(
                                get: { !preferences.alertDisabledCalendarIDs.contains(calendar.id) },
                                set: { preferences.setAlert(forCalendar: calendar.id, enabled: $0) }
                            ))
                            .toggleStyle(.switch).labelsHidden()
                            .accessibilityLabel(calendar.title)
                        }
                    }
                }
            }
        }
        .disabled(!preferences.alertsEnabled)

        HStack {
            Spacer()
            Button(L10n.t("Show a Test Alert")) { AppController.shared.showTestAlert() }
                .buttonStyle(.glass)
        }
        PaneFootnote(text: L10n.t("The alert never takes the keyboard: what you are typing is never interrupted. Click it to use ↩ to join, ⌘S to snooze and Esc to dismiss, or join with the global shortcut."))
    }
}
