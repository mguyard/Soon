import AppKit
import SwiftUI

/// Actions de l'alerte avant une réunion.
struct AlertActions {
    let join: @MainActor (Meeting) -> Void
    let snooze: @MainActor (Int) -> Void
    let dismiss: @MainActor () -> Void
}

/// Panneau de l'alerte. Il ne prend pas le clavier à l'apparition (la frappe en cours n'est
/// jamais interrompue) ; après un clic, ↩︎, ⌘S et Échap fonctionnent.
private final class AlertPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Le premier clic sur un bouton agit tout de suite, sans activer Soon d'abord (comme le HUD de Recto).
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Alerte avant une réunion, présentée comme une notification : carte Liquid Glass en haut à droite
/// de chaque écran (ou de l'écran principal), qui suit l'apparence du système (clair, sombre,
/// transparence réduite, contraste augmenté). Au-dessus des apps en plein écran et sur tous les
/// Spaces ; elle reste jusqu'à une réponse ou 5 min après le début. Créée à l'affichage, libérée
/// à la fermeture.
@MainActor
final class AlertWindowController {
    let group: AlertGroup
    private let actions: AlertActions
    /// Un panneau par écran, avec l'écran où il se place.
    private var panels: [(panel: NSPanel, screen: NSScreen)] = []
    private var autoClose: Task<Void, Never>?
    private var closed = false
    /// Hauteur du panneau, marges transparentes comprises (empilement des cartes).
    private(set) var height: CGFloat = 0

    /// Glissement depuis la droite à l'apparition, comme les notifications.
    static let slideDistance: CGFloat = 40

    init(group: AlertGroup, actions: AlertActions) {
        self.group = group
        self.actions = actions
    }

    /// Position d'un panneau : en haut à droite de l'écran, sous les cartes déjà affichées.
    private func frame(on screen: NSScreen, size: NSSize, topOffset: CGFloat) -> NSRect {
        let visible = screen.visibleFrame
        return NSRect(origin: NSPoint(x: visible.maxX - size.width, y: visible.maxY - size.height - topOffset), size: size)
    }

    /// `topOffset` : place occupée par les cartes au-dessus (`AlertStack`).
    func show(preferences: Preferences = .shared, topOffset: CGFloat = 0) {
        let screens = preferences.alertScreens == .all ? NSScreen.screens : [NSScreen.main].compactMap { $0 }
        let canSnooze = AlertPlanner.snoozeDate(for: group, minutes: AlertPlanner.snoozeChoices[0], now: Date(),
                                                settings: preferences.alertSettings) != nil
        let model = AlertModel(group: group, canSnooze: canSnooze, snoozeMinutes: preferences.snoozeMinutes)
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        for screen in screens {
            let host = FirstClickHostingView(rootView: AlertView(model: model, actions: wrappedActions()))
            host.layoutSubtreeIfNeeded()
            let size = host.fittingSize
            height = size.height
            let origin = frame(on: screen, size: size, topOffset: topOffset).origin

            let panel = AlertPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered, defer: false)
            // Au-dessus d'une présentation ou d'une vidéo en plein écran.
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.isReleasedWhenClosed = false
            panel.hidesOnDeactivate = false
            panel.canHide = false
            // Invisible dans les partages et enregistrements d'écran (réglage, activé par défaut).
            panel.sharingType = preferences.alertHiddenFromScreenSharing ? .none : .readOnly
            panel.contentView = host

            if reduceMotion {
                panel.setFrameOrigin(origin)
            } else {
                panel.alphaValue = 0
                panel.setFrameOrigin(NSPoint(x: origin.x + Self.slideDistance, y: origin.y))
            }
            panel.orderFrontRegardless()
            if !reduceMotion {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.3
                    context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    // setFrameOrigin ne s'anime pas sur une fenêtre : setFrame, si.
                    panel.animator().setFrame(NSRect(origin: origin, size: size), display: true)
                    panel.animator().alphaValue = 1
                }
            }
            panels.append((panel, screen))
        }
        if preferences.alertSound { NSSound.beep() }
        announce()
        Log.alert.info("Alerte affichée (\(self.group.meetings.count) réunion(s))")

        // Sans réponse, l'alerte se retire après le délai choisi (5 min par défaut), et toujours au
        // plus tard à la fin de la réunion.
        let limit = AlertPlanner.removalDate(for: group, settings: preferences.alertSettings)
        autoClose = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(max(1, limit.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self?.actions.dismiss()
        }
    }

    func close() {
        guard !closed else { return }
        closed = true
        autoClose?.cancel()
        let closing = panels.map(\.panel)
        panels.removeAll()
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard !reduceMotion else {
            closing.forEach { $0.orderOut(nil); $0.contentView = nil }
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            closing.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: {
            Task { @MainActor in closing.forEach { $0.orderOut(nil); $0.contentView = nil } }
        })
    }

    /// Remonte la carte quand une carte au-dessus part.
    func move(topOffset: CGFloat) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for (panel, screen) in panels {
            let target = frame(on: screen, size: panel.frame.size, topOffset: topOffset)
            if reduceMotion {
                panel.setFrame(target, display: true)
            } else {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.25
                    context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                    panel.animator().setFrame(target, display: true)
                }
            }
        }
    }

    /// Une action ferme d'abord l'alerte (une seule fois, même avec plusieurs écrans).
    private func wrappedActions() -> AlertActions {
        AlertActions(
            join: { [weak self] meeting in self?.actions.join(meeting) },
            snooze: { [weak self] minutes in self?.actions.snooze(minutes) },
            dismiss: { [weak self] in self?.actions.dismiss() }
        )
    }

    /// VoiceOver annonce l'alerte dès son apparition.
    private func announce() {
        let titles = ListFormatter.localizedString(byJoining: group.meetings.map(\.displayTitle))
        let message = L10n.f("Meeting starting soon: %@", titles)
        guard let element = panels.first?.panel else { return }
        NSAccessibility.post(element: element, notification: .announcementRequested,
                             userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}

/// Cartes d'alerte empilées, comme les notifications : la plus ancienne en haut, chacune avec ses
/// boutons et son propre retrait ; quand une carte part, les suivantes remontent.
@MainActor
final class AlertStack {
    private(set) var cards: [AlertWindowController] = []

    /// Les marges transparentes de deux cartes voisines se chevauchent : un seul écart entre elles.
    private func offset(before index: Int) -> CGFloat {
        cards.prefix(index).reduce(0) { $0 + $1.height - AlertView.margin }
    }

    func show(_ card: AlertWindowController) {
        card.show(topOffset: offset(before: cards.count))
        cards.append(card)
    }

    func close(_ card: AlertWindowController) {
        guard let index = cards.firstIndex(where: { $0 === card }) else { return }
        cards.remove(at: index)
        card.close()
        for (position, remaining) in cards.enumerated() where position >= index {
            remaining.move(topOffset: offset(before: position))
        }
    }
}

/// Contenu figé de l'alerte (la réunion ne change pas pendant son affichage).
struct AlertModel {
    let group: AlertGroup
    let canSnooze: Bool
    let snoozeMinutes: Int
}

/// Carte de l'alerte, façon notification.
struct AlertView: View {
    let model: AlertModel
    let actions: AlertActions
    /// Marge transparente autour de la carte (aucune dans l'aperçu de la présentation).
    var outerMargin = AlertView.margin
    /// Aperçu (présentation) : sans raccourcis clavier, qui prendraient ↩︎ et Échap à la fenêtre.
    var isPreview = false
    @Environment(\.colorSchemeContrast) private var contrast
    private let formatter = CountdownFormatter()

    static let width: CGFloat = 370
    /// Marge transparente autour de la carte : place de l'ombre du verre, distance au bord de l'écran.
    static let margin: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            ForEach(model.group.meetings) { meeting in
                row(meeting)
            }
            buttons
        }
        .padding(16)
        .frame(width: Self.width, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .overlay {
            if contrast == .increased {
                RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.primary.opacity(0.6), lineWidth: 1)
            }
        }
        .padding(outerMargin)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.t("Starting soon"))
    }

    /// En-tête et décompte à la seconde (seulement dans cette fenêtre). Après l'heure de début :
    /// « Maintenant » pendant la première minute, puis « Commencée depuis 1:00 », en orange, jusqu'au
    /// retrait de l'alerte.
    private var header: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = Int(model.group.start.timeIntervalSince(context.date).rounded(.up))
            let elapsed = max(0, Int(context.date.timeIntervalSince(model.group.start)))
            // « Maintenant » pendant la première minute, puis « Commencée depuis 1:00 ».
            let late = remaining <= 0 && elapsed >= Self.lateThreshold
            HStack(spacing: 8) {
                Image(nsImage: StatusItemController.appIcon)
                    .resizable().frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                if late {
                    Text(L10n.f("Started %@ ago", Self.clock(elapsed)))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.orange)
                        .contentTransition(.numericText())
                        .accessibilityLabel(L10n.f("Started %@ ago", formatter.spoken(minutes: max(1, elapsed / 60))))
                } else {
                    Text(L10n.t("Starting soon"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if !late { countdown(remaining) }
                dismissButton
            }
        }
    }

    /// Décompte, puis « Maintenant » à l'heure de début.
    private func countdown(_ remaining: Int) -> some View {
        Text(remaining > 0 ? Self.clock(remaining) : L10n.t("Now"))
            .font(.system(size: 17, weight: .semibold, design: .rounded).monospacedDigit())
            .contentTransition(.numericText())
            .accessibilityLabel(remaining > 0 ? L10n.f("Starts in %@", formatter.spoken(minutes: max(1, remaining / 60))) : L10n.t("Now"))
    }

    /// Temps écoulé après le début à partir duquel l'alerte affiche « Commencée depuis ».
    static let lateThreshold = 60

    /// Ignorer : croix de l'en-tête, comme une notification (Échap une fois l'alerte cliquée).
    private var dismissButton: some View {
        Group {
            Button {
                actions.dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 22, height: 22)
                    .contentShape(.circle)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.small)
            .keyboardShortcut(isPreview ? nil : .cancelAction)
            .help(L10n.t("Dismiss"))
            .accessibilityLabel(L10n.t("Dismiss"))
        }
    }

    static func clock(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let rest = seconds % 60
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, rest) : String(format: "%d:%02d", minutes, rest)
    }

    private func row(_ meeting: Meeting) -> some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(.sRGB, red: meeting.calendarColor.red, green: meeting.calendarColor.green, blue: meeting.calendarColor.blue))
                .frame(width: 4)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(meeting.displayTitle)
                    .font(.headline)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Text(formatter.range(meeting.start, meeting.end))
                    .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    if let link = meeting.link {
                        Label(link.displayName, systemImage: link.source == .ai ? "sparkles" : "video.fill")
                    } else {
                        Label(L10n.t("No video link"), systemImage: "video.slash")
                    }
                    if meeting.attendeeCount > 0 {
                        Label(meeting.attendeeCount == 1 ? L10n.t("1 attendee") : L10n.f("%lld attendees", Int64(meeting.attendeeCount)),
                              systemImage: "person.2.fill")
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 6)
            if model.group.meetings.count > 1 {
                Button(L10n.t("Join")) { actions.join(meeting) }
                    .buttonStyle(.glass)
                    .controlSize(.small)
                    .accessibilityLabel(L10n.f("Join %@", meeting.displayTitle))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            if model.canSnooze {
                Menu {
                    ForEach(AlertPlanner.snoozeChoices, id: \.self) { minutes in
                        Button(L10n.f("Snooze %lld min", Int64(minutes))) { actions.snooze(minutes) }
                    }
                } label: {
                    Text(L10n.f("Snooze %lld min", Int64(model.snoozeMinutes)))
                } primaryAction: {
                    actions.snooze(model.snoozeMinutes)
                }
                .menuStyle(.button)
                .buttonStyle(.glass)
                .fixedSize()
                .help("⌘S")
                // ⌘S : report par défaut (le menu à côté propose 1, 2 ou 5 min).
                if !isPreview {
                    Button("") { actions.snooze(model.snoozeMinutes) }
                        .keyboardShortcut("s", modifiers: .command)
                        .frame(width: 0, height: 0).opacity(0)
                        .accessibilityHidden(true)
                }
            }
            Spacer(minLength: 0)
            if let first = model.group.meetings.first {
                // Style propre, toujours à la couleur d'accent : le bouton système se griserait, car
                // Soon n'est presque jamais l'app active quand l'alerte arrive.
                Button(first.link == nil ? L10n.t("Open in Calendar") : L10n.t("Join")) { actions.join(first) }
                    .keyboardShortcut(isPreview ? nil : .defaultAction)
                    .buttonStyle(AccentCapsuleButtonStyle())
            }
        }
        .controlSize(.regular)
    }
}

/// Bouton principal de l'alerte : capsule à la couleur d'accent, active même quand Soon ne l'est pas.
private struct AccentCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Color.accentColor.opacity(configuration.isPressed ? 0.75 : 1), in: .capsule)
            .contentShape(.capsule)
    }
}
