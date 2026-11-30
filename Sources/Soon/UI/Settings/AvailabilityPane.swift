import SwiftUI

// Section Disponibilités : jours et heures de travail, pause déjeuner, créneaux proposés.

struct AvailabilityPane: View {
    @ObservedObject private var preferences = Preferences.shared
    private let formatter = CountdownFormatter()

    var body: some View {
        PaneSection(title: L10n.t("WORKING HOURS"))
        GlassGroup {
            OnboardingRow(tile: rowTile("calendar", TilePalette.orange), title: L10n.t("Working days")) {
                WorkdayPicker(workdays: $preferences.workdays)
            }
            OnboardingRow(tile: rowTile("briefcase.fill", TilePalette.brown), title: L10n.t("Working hours")) {
                timeRange($preferences.workStartMinutes, $preferences.workEndMinutes)
            }
            OnboardingRow(tile: rowTile("fork.knife", TilePalette.green), title: L10n.t("Lunch break")) {
                RowToggle(isOn: $preferences.lunchEnabled)
            }
            OnboardingRow(tile: rowTile("clock.fill", TilePalette.gray), title: L10n.t("Lunch hours"), divider: false) {
                timeRange($preferences.lunchStartMinutes, $preferences.lunchEndMinutes)
            }
            .disabled(!preferences.lunchEnabled)
        }
        PaneFootnote(text: L10n.t("Also used for the largest free slot of the daily summary."))

        PaneSection(title: L10n.t("AVAILABLE SLOTS"))
        GlassGroup {
            OnboardingRow(tile: rowTile("hourglass", TilePalette.teal), title: L10n.t("Meeting length")) {
                Picker("", selection: $preferences.slotDurationMinutes) {
                    ForEach(Preferences.slotDurationChoices, id: \.self) { minutes in
                        Text(formatter.duration(minutes: minutes)).tag(minutes)
                    }
                }
                .labelsHidden().fixedSize()
            }
            OnboardingRow(tile: rowTile("arrow.left.and.right", TilePalette.blue), title: L10n.t("Free time around events"),
                          detail: L10n.t("Kept before and after each event.")) {
                Picker("", selection: $preferences.slotBufferMinutes) {
                    ForEach(Preferences.slotBufferChoices, id: \.self) { minutes in
                        Text(minutes == 0 ? L10n.t("None") : formatter.duration(minutes: minutes)).tag(minutes)
                    }
                }
                .labelsHidden().fixedSize()
            }
            OnboardingRow(tile: rowTile("timer", TilePalette.pink), title: L10n.t("Earliest start"),
                          detail: L10n.t("No slot sooner than this from now.")) {
                Picker("", selection: $preferences.slotNoticeMinutes) {
                    ForEach(Preferences.slotNoticeChoices, id: \.self) { minutes in
                        Text(Self.noticeLabel(minutes)).tag(minutes)
                    }
                }
                .labelsHidden().fixedSize()
            }
            OnboardingRow(tile: rowTile("calendar.day.timeline.left", TilePalette.purple), title: L10n.t("Spread the slots"),
                          detail: L10n.t("Mornings end when the lunch break starts, or at noon without one."), divider: false) {
                Self.spreadPicker($preferences.slotSpread)
            }
        }
        PaneFootnote(text: L10n.t("In the menu, Available Slots shows the next three over two weeks; click one to copy it. Events of the checked calendars take up time, except declined ones and those marked free. All-day events count only when marked out of office."))
    }

    /// Libellé du délai avant le premier créneau (aussi utilisé par la présentation).
    static func noticeLabel(_ minutes: Int) -> String {
        switch minutes {
        case 0: return L10n.t("Right away")
        case 1440: return L10n.t("In 24 hours")
        default: return L10n.f("In %@", CountdownFormatter().duration(minutes: minutes))
        }
    }

    /// Choix de la répartition des créneaux (aussi utilisé par la présentation).
    static func spreadPicker(_ selection: Binding<SlotSpread>) -> some View {
        Picker("", selection: selection) {
            Text(L10n.t("No")).tag(SlotSpread.none)
            Text(L10n.t("One per half day")).tag(SlotSpread.halfDay)
            Text(L10n.t("One per day")).tag(SlotSpread.day)
        }
        .labelsHidden().fixedSize()
    }

    private func timeRange(_ start: Binding<Int>, _ end: Binding<Int>) -> some View {
        HStack(spacing: 6) {
            TimeOfDayPicker(minutes: start)
            Text(verbatim: "–").accessibilityHidden(true)
            TimeOfDayPicker(minutes: end)
        }
    }
}

/// Heure de la journée, enregistrée en minutes depuis minuit.
struct TimeOfDayPicker: View {
    @Binding var minutes: Int

    var body: some View {
        DatePicker("", selection: Binding(
            get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(TimeInterval(minutes * 60)) },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        ), displayedComponents: .hourAndMinute)
        .labelsHidden()
        .fixedSize()
    }
}

/// Jours travaillés : une pastille par jour, dans l'ordre de la semaine du système.
struct WorkdayPicker: View {
    @Binding var workdays: Set<Int>
    var size: CGFloat = 24

    private var ordered: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ordered, id: \.self) { day in
                let selected = workdays.contains(day)
                Button {
                    if selected { workdays.remove(day) } else { workdays.insert(day) }
                } label: {
                    Text(Calendar.current.veryShortStandaloneWeekdaySymbols[day - 1])
                        .font(.system(size: size / 2, weight: .semibold))
                        .foregroundStyle(selected ? .white : .primary)
                        .frame(width: size, height: size)
                        .background(selected ? Color.accentColor : Color.primary.opacity(0.08), in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Calendar.current.standaloneWeekdaySymbols[day - 1])
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}
