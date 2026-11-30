import AppKit
import SwiftUI

// Pages Bienvenue et Calendrier, et les éléments communs des pages. Les pages de réglages sont
// dans OnboardingSetupPages.swift. Chaque réglage modifié ici est enregistré aussitôt.

/// Texte à gauche, démonstration à droite (comme les pages de Recto).
struct OnboardingPageLayout<Left: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right
    /// Verre légèrement éclairci (comme Recto) ; sans teinte pour les captures hors écran,
    /// qui ne savent pas rendre un verre teinté.
    @MainActor static var tinted: Bool { OnboardingView.animatedBackground }

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            VStack(alignment: .leading, spacing: 24) { left }
                .frame(width: 400, alignment: .leading)
                .frame(maxHeight: .infinity, alignment: .top)
            VStack(spacing: 16) { right }
                .padding(22)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .glassEffect(Self.tinted ? .regular.tint(.white.opacity(0.08)) : .regular, in: .rect(cornerRadius: 26))
        }
    }
}

/// Icône, titre et texte d'introduction d'une page.
struct PageHeader<Icon: View>: View {
    @ViewBuilder var icon: Icon
    let title: String
    let lead: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                icon.frame(width: 64, height: 64)
                Text(title)
                    .font(.system(size: 25, weight: .bold))
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(lead).font(.system(size: 15)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 12)
    }
}

/// Icône de Soon qui flotte doucement (arrêtée si « Réduire les animations »).
struct SoonIcon: View {
    var size: CGFloat = 64
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        Image(nsImage: StatusItemController.appIcon)
            .resizable().interpolation(.high)
            .frame(width: size, height: size)
            .offset(y: floating ? -size * 0.06 : 0)
            .shadow(color: .black.opacity(0.22), radius: size * 0.08, y: size * 0.06)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.5).repeatForever()) { floating = true }
            }
            .accessibilityHidden(true)
    }
}

/// Ligne de réglage de la présentation : plus compacte que celle des réglages, pour laisser
/// de la place à la démonstration et au texte.
struct OnboardingOption<Trailing: View>: View {
    let symbol: String
    let colors: [Color]
    let title: String
    var detail: String? = nil
    var divider = true
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                AppTile(symbol: symbol, colors: colors, size: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 12.5, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                    if let detail {
                        Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 8)
                trailing.controlSize(.small)
            }
            .padding(.vertical, 8)
            if divider { Divider().opacity(0.6) }
        }
    }
}

/// Barre des menus d'exemple : l'icône de Soon et son décompte.
struct MenuBarSample: View {
    let display: StatusDisplay
    /// Icône surlignée, comme quand son menu est ouvert (démonstrations).
    var highlighted = false

    var body: some View {
        HStack(spacing: 14) {
            Spacer()
            Image(systemName: "wifi").foregroundStyle(.secondary)
            HStack(spacing: 5) {
                if display.showsGlyph {
                    Image(nsImage: MenuBarGlyph.image(display.glyph)).renderingMode(.template)
                }
                if let text = display.text { Text(text).monospacedDigit() }
            }
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(highlighted ? AnyShapeStyle(Color.accentColor.opacity(0.3)) : AnyShapeStyle(.quaternary), in: .rect(cornerRadius: 5))
            .demoTarget("menuBarItem")
            Text(Date.now.formatted(date: .omitted, time: .shortened)).foregroundStyle(.secondary)
        }
        .font(.system(size: 13))
        .padding(.horizontal, 14)
        .frame(height: 30)
        .background(.regularMaterial, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.f("Preview: %@", display.text ?? display.accessibilityLabel))
    }
}

// MARK: - 1. Bienvenue

struct WelcomePage: View {
    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { SoonIcon() }, title: L10n.t("Your next meeting, at a glance"),
                       lead: L10n.t("Soon shows in the menu bar how long until your next meeting, and gets you into it in one keystroke."))
            VStack(alignment: .leading, spacing: 12) {
                feature("menubar.rectangle", TilePalette.blue, L10n.t("A discreet countdown, never the title: safe for screen sharing."))
                feature("video.fill", TilePalette.green, L10n.t("Join with one click or ⌃⌥J, in Teams, Zoom or Meet."))
                feature("bell.badge.fill", TilePalette.pink, L10n.t("An alert just before it starts, even in full screen."))
                feature("calendar.badge.clock", TilePalette.teal, L10n.t("Your next free slots, copied in one click."))
                feature("lock.fill", TilePalette.gray, L10n.t("No account, no server: everything stays on this Mac."))
            }
        } right: {
            AgendaClickDemo(display: MenuBarPreview.display(settings: StatusDisplaySettings()))
        }
    }

    private func feature(_ symbol: String, _ colors: [Color], _ text: String) -> some View {
        HStack(spacing: 12) {
            AppTile(symbol: symbol, colors: colors, size: 30)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Agenda d'exemple (fictif), comme dans le menu de Soon.
struct AgendaSample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("Next").uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            row(color: TilePalette.blue[1], time: "10:00–10:30", title: L10n.t("Weekly team sync"), provider: "Teams")
            row(color: TilePalette.orange[1], time: "11:00–11:45", title: L10n.t("Customer workshop"), provider: "Zoom")
            row(color: TilePalette.green[1], time: "14:30–15:30", title: L10n.t("Security steering committee"), provider: "Meet")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private func row(color: Color, time: String, title: String, provider: String) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(verbatim: time).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
            Text(title).font(.callout).lineLimit(1)
            Spacer()
            Text(verbatim: provider).font(.caption).foregroundStyle(.secondary)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(.quaternary, in: .capsule)
        }
    }
}

// MARK: - 2. Calendrier

struct CalendarAccessPage: View {
    var model: OnboardingModel

    var body: some View {
        OnboardingPageLayout {
            PageHeader(icon: { AppTile(symbol: "calendar", colors: TilePalette.orange, size: 56) },
                       title: L10n.t("Read your calendars"),
                       lead: L10n.t("Soon reads the events of the accounts set up in Calendar (Exchange, iCloud, Google…) to find your next meeting and its link."))
            OnboardingNotice(symbol: "lock.shield.fill",
                             text: L10n.t("Nothing leaves this Mac. Soon never changes your events."))
            if model.access == .granted {
                OnboardingNotice(symbol: "checkmark.circle.fill",
                                 text: L10n.t("Access allowed. Uncheck the calendars Soon should ignore, such as birthdays or holidays."),
                                 tint: .green)
            }
        } right: {
            if model.access == .granted {
                CalendarChoiceList(calendars: model.calendars)
            } else {
                accessRequest
            }
        }
    }

    @ViewBuilder
    private var accessRequest: some View {
            Spacer()
            switch model.access {
            case .granted:
                EmptyView()
            case .notDetermined:
                AppTile(symbol: "calendar.badge.clock", colors: TilePalette.orange, size: 72)
                Button(L10n.t("Allow Access to Calendar")) { model.requestAccess() }
                    .buttonStyle(.glassProminent).controlSize(.large)
                Text(L10n.t("macOS asks you to confirm.")).font(.callout).foregroundStyle(.secondary)
            case .denied:
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 48)).foregroundStyle(.orange)
                    .accessibilityHidden(true)
                Text(L10n.t("Access was refused")).font(.title3.weight(.semibold))
                Text(L10n.t("Allow Soon in System Settings › Privacy & Security › Calendars, then come back here."))
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button(L10n.t("Open System Settings")) { model.requestAccess() }.buttonStyle(.glass)
            }
            Spacer()
    }
}

/// Calendriers à utiliser, groupés par compte (comme Réglages › Calendriers).
private struct CalendarChoiceList: View {
    let calendars: [CalendarInfo]
    @ObservedObject private var preferences = Preferences.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("Calendars to use").uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(groupedByAccount(calendars), id: \.account) { group in
                        Text(group.account).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                            .padding(.top, 6)
                        ForEach(group.calendars) { calendar in
                            HStack(spacing: 8) {
                                Circle().fill(Color(.sRGB, red: calendar.color.red, green: calendar.color.green,
                                                    blue: calendar.color.blue))
                                    .frame(width: 10, height: 10)
                                    .accessibilityHidden(true)
                                Text(calendar.title).lineLimit(1)
                                Spacer(minLength: 8)
                                Toggle("", isOn: Binding(
                                    get: { !preferences.disabledCalendarIDs.contains(calendar.id) },
                                    set: { preferences.setCalendar(calendar.id, enabled: $0) }
                                ))
                                .toggleStyle(.switch).controlSize(.small).labelsHidden()
                                .accessibilityLabel(calendar.title)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
