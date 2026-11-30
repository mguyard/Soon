import SwiftUI

// Démonstrations animées de la présentation (comme Recto) : un pointeur de souris se déplace,
// clique, et l'élément apparaît. Chaque démonstration se joue une fois à l'ouverture de la page,
// s'arrête sur son état final, et « Rejouer » la relance (pas de boucle sans fin : moins de
// distraction, et rien ne tourne pendant qu'on règle). État final directement avec « Réduire
// les animations » et dans les captures hors écran.

// MARK: - Pointeur

/// Cible du pointeur : un élément marqué par `demoTarget`, et le point visé dans son cadre.
struct DemoAim: Equatable {
    let id: String
    var unit = UnitPoint.center
}

struct DemoTargetKey: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { $1 }
    }
}

extension View {
    /// Élément que le pointeur de démonstration peut viser.
    func demoTarget(_ id: String) -> some View {
        anchorPreference(key: DemoTargetKey.self, value: .bounds) { [id: $0] }
    }

    /// Pointeur de souris par-dessus la démonstration ; sans cible, il attend en bas à droite.
    func demoPointer(aim: DemoAim?, clicking: Bool, visible: Bool) -> some View {
        overlayPreferenceValue(DemoTargetKey.self) { anchors in
            GeometryReader { proxy in
                let point: CGPoint = {
                    guard let aim, let anchor = anchors[aim.id] else {
                        return CGPoint(x: proxy.size.width * 0.82, y: proxy.size.height * 0.92)
                    }
                    let rect = proxy[anchor]
                    return CGPoint(x: rect.minX + rect.width * aim.unit.x, y: rect.minY + rect.height * aim.unit.y)
                }()
                DemoPointer(clicking: clicking)
                    .position(x: point.x + 7, y: point.y + 10)   // la pointe de la flèche sur le point visé
                    .opacity(visible ? 1 : 0)
                    .animation(.easeInOut(duration: 0.7), value: aim)
                    // Le pointeur n'apparaît que pendant la démonstration, puis s'efface.
                    .animation(.easeInOut(duration: 0.3), value: visible)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Flèche de souris, avec une onde au clic.
struct DemoPointer: View {
    let clicking: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .fill(Color.accentColor.opacity(0.35))
                .frame(width: 30, height: 30)
                .scaleEffect(clicking ? 1.3 : 0.2)
                .opacity(clicking ? 1 : 0)
                .offset(x: -15, y: -15)
            Image(systemName: "cursorarrow")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.black)
                .shadow(color: .white, radius: 0.6)
                .shadow(color: .white, radius: 0.6)
                .shadow(color: .black.opacity(0.3), radius: 3, y: 2)
                .scaleEffect(clicking ? 0.85 : 1, anchor: .topLeading)
        }
        .frame(width: 20, height: 22, alignment: .topLeading)
    }
}

/// Animer ? Non avec « Réduire les animations », ni pour les captures hors écran.
@MainActor
func demoAnimated(_ reduceMotion: Bool) -> Bool {
    !reduceMotion && OnboardingView.animatedBackground
}

/// Pause d'une démonstration ; lève une erreur quand la page disparaît (lecture arrêtée).
func demoPause(_ seconds: Double) async throws {
    try await Task.sleep(for: .seconds(seconds))
}

// MARK: - Légende et « Rejouer » (comme Recto)

/// En haut d'une démonstration : son nom, et « Rejouer » une fois qu'elle est finie.
struct DemoCaption: View {
    let title: String
    let playing: Bool
    let replay: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack {
            Text(title.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary).tracking(0.6)
            Spacer()
            if demoAnimated(reduceMotion) {
                Button(L10n.t("Replay"), systemImage: "arrow.clockwise", action: replay)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.borderless)
                    .opacity(playing ? 0 : 1)
                    .disabled(playing)
            }
        }
    }
}

/// Touches du raccourci en grand, dessinées à leur taille (une version agrandie serait floue).
struct DemoKeyCaps: View {
    let display: String
    var pressed = false

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(KeyCaps.keys(of: display).enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(pressed ? .white : .primary)
                    .frame(minWidth: 38, minHeight: 36)
                    .padding(.horizontal, 4)
                    .background {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(pressed ? AnyShapeStyle(LinearGradient(colors: TilePalette.indigo, startPoint: .topLeading, endPoint: .bottomTrailing))
                                          : AnyShapeStyle(.background))
                            .shadow(color: .black.opacity(pressed ? 0 : 0.18), radius: 0, y: pressed ? 0 : 2.5)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(.primary.opacity(pressed ? 0 : 0.14), lineWidth: 0.5)
                    }
                    .offset(y: pressed ? 2 : 0)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(display)
    }
}

/// Carte « Ouverture dans Microsoft Teams… » : la réunion qui s'ouvre (pages 4 et 5).
struct OpeningMeetingCard: View {
    var spinning = true

    var body: some View {
        HStack(spacing: 12) {
            AppTile(symbol: "video.fill", colors: TilePalette.blue, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("Weekly team sync")).font(.headline)
                Text(L10n.t("Opening in Microsoft Teams…")).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if spinning { ProgressView().controlSize(.small) }
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
    }
}

// MARK: - Clic sur l'icône : l'agenda s'ouvre (pages 1 et 3)

struct AgendaClickDemo: View {
    let display: StatusDisplay
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var run = 0
    @State private var playing = false
    @State private var aim: DemoAim?
    @State private var clicking = false
    @State private var open = false

    var body: some View {
        VStack(spacing: 0) {
            DemoCaption(title: L10n.t("Click the icon"), playing: playing) { run += 1 }
            Spacer(minLength: 12)
            VStack(spacing: 10) {
                MenuBarSample(display: display, highlighted: open)
                AgendaSample()
                    .scaleEffect(open ? 1 : 0.96, anchor: .top)
                    .opacity(open ? 1 : 0)
                    .offset(y: open ? 0 : -8)
            }
            Spacer(minLength: 12)
        }
        .frame(maxHeight: .infinity)
        .demoPointer(aim: aim, clicking: clicking, visible: demoAnimated(reduceMotion) && playing)
        .task(id: run) { await play() }
    }

    private func play() async {
        guard demoAnimated(reduceMotion) else { open = true; return }
        playing = true
        defer { playing = false }
        do {
            open = false
            aim = nil
            try await demoPause(0.8)
            aim = DemoAim(id: "menuBarItem")
            try await demoPause(0.9)
            withAnimation(.easeOut(duration: 0.35)) { clicking = true }
            try await demoPause(0.15)
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) { open = true }
            try await demoPause(0.25)
            clicking = false
            aim = nil
            try await demoPause(0.7)
        } catch {}
    }
}

// MARK: - Créneaux disponibles (page 6)

struct SlotsDemo: View {
    let display: StatusDisplay
    let slots: [DateInterval]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var run = 0
    @State private var playing = false
    @State private var aim: DemoAim?
    @State private var clicking = false
    @State private var menuOpen = false
    @State private var submenuOpen = false
    @State private var copied = false
    private let formatter = CountdownFormatter()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DemoCaption(title: L10n.t("Copy a slot"), playing: playing) { run += 1 }
            Spacer(minLength: 12)
            VStack(alignment: .leading, spacing: 8) {
            MenuBarSample(display: display, highlighted: menuOpen)
            HStack(alignment: .top, spacing: 6) {
                menu
                    .opacity(menuOpen ? 1 : 0)
                    .offset(y: menuOpen ? 0 : -6)
                submenu
                    .opacity(submenuOpen ? 1 : 0)
                    .offset(x: submenuOpen ? 0 : -6)
            }
            HStack {
                Spacer()
                Label(L10n.t("1 slot copied"), systemImage: "doc.on.clipboard")
                    .font(.callout.weight(.medium))
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.regularMaterial, in: .capsule)
                    .opacity(copied ? 1 : 0)
                    .scaleEffect(copied ? 1 : 0.9)
                Spacer()
            }
            }
            Spacer(minLength: 12)
        }
        .frame(maxHeight: .infinity)
        .demoPointer(aim: aim, clicking: clicking, visible: demoAnimated(reduceMotion) && playing)
        .task(id: run) { await play() }
    }

    private var menu: some View {
        VStack(alignment: .leading, spacing: 2) {
            placeholder(0.75)
            placeholder(0.55)
            Divider().padding(.vertical, 3)
            HStack {
                Image(systemName: "calendar.badge.clock").foregroundStyle(.secondary)
                Text(L10n.t("Available Slots")).lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            }
            .font(.caption)
            .padding(.horizontal, 6).padding(.vertical, 4)
            .background(submenuOpen ? Color.accentColor.opacity(0.22) : .clear, in: .rect(cornerRadius: 5))
            .demoTarget("slotsItem")
        }
        .padding(8)
        .frame(width: 176)
        .background(.regularMaterial, in: .rect(cornerRadius: 10))
    }

    private var submenu: some View {
        VStack(alignment: .leading, spacing: 2) {
            if slots.isEmpty {
                Text(L10n.t("No available slot in the next two weeks")).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(Array(slots.prefix(3).enumerated()), id: \.offset) { index, slot in
                HStack(spacing: 6) {
                    Text(FreeSlotFormatter.menuDay(slot.start, now: Date(), formatter: formatter))
                        .foregroundStyle(.secondary).lineLimit(1)
                        .frame(width: 78, alignment: .leading)
                    Text(formatter.range(slot.start, slot.end)).monospacedDigit().lineLimit(1)
                }
                .font(.caption)
                .padding(.horizontal, 6).padding(.vertical, 4)
                .background(index == 0 && copied ? Color.accentColor.opacity(0.22) : .clear, in: .rect(cornerRadius: 5))
                .demoTarget("slot\(index)")
            }
        }
        .padding(8)
        .frame(width: 196, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 10))
    }

    private func placeholder(_ width: CGFloat) -> some View {
        Capsule().fill(.quaternary).frame(width: 150 * width, height: 8).padding(.horizontal, 6).padding(.vertical, 5)
    }

    private func click() async throws {
        withAnimation(.easeOut(duration: 0.35)) { clicking = true }
        try await demoPause(0.3)
        clicking = false
    }

    /// Se termine menus ouverts, créneau copié : l'état final reste lisible.
    private func play() async {
        guard demoAnimated(reduceMotion) else { menuOpen = true; submenuOpen = true; return }
        playing = true
        defer { playing = false }
        do {
            menuOpen = false; submenuOpen = false; copied = false
            aim = nil
            try await demoPause(0.8)
            aim = DemoAim(id: "menuBarItem")
            try await demoPause(0.9)
            try await click()
            withAnimation(.spring(duration: 0.35, bounce: 0.15)) { menuOpen = true }
            aim = DemoAim(id: "slotsItem", unit: UnitPoint(x: 0.6, y: 0.5))
            try await demoPause(0.9)
            withAnimation(.spring(duration: 0.35, bounce: 0.15)) { submenuOpen = true }
            guard !slots.isEmpty else { aim = nil; return }
            aim = DemoAim(id: "slot0", unit: UnitPoint(x: 0.6, y: 0.5))
            try await demoPause(0.9)
            try await click()
            withAnimation(.spring(duration: 0.35, bounce: 0.2)) { copied = true }
            try await demoPause(0.4)
            aim = nil
            try await demoPause(0.7)
        } catch {}
    }
}

// MARK: - Raccourci : la réunion s'ouvre (page 4)

struct JoinDemo: View {
    let shortcut: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var run = 0
    @State private var playing = false
    @State private var pressed = false
    @State private var opened = false

    var body: some View {
        VStack(spacing: 0) {
            DemoCaption(title: L10n.t("Press the shortcut"), playing: playing) { run += 1 }
            Spacer(minLength: 12)
            VStack(spacing: 18) {
                DemoKeyCaps(display: shortcut, pressed: pressed)
                OpeningMeetingCard(spinning: playing)
                    .opacity(opened ? 1 : 0)
                    .offset(y: opened ? 0 : 10)
            }
            Spacer(minLength: 12)
        }
        .frame(maxHeight: .infinity)
        .task(id: run) { await play() }
    }

    private func play() async {
        guard demoAnimated(reduceMotion) else { opened = true; return }
        playing = true
        defer { playing = false }
        do {
            opened = false
            try await demoPause(1)
            withAnimation(.easeOut(duration: 0.12)) { pressed = true }
            try await demoPause(0.35)
            withAnimation(.easeOut(duration: 0.12)) { pressed = false }
            withAnimation(.spring(duration: 0.5, bounce: 0.25)) { opened = true }
            try await demoPause(1.5)
        } catch {}
    }
}

// MARK: - L'alerte arrive, on rejoint (page 5)

struct AlertDemo: View {
    /// Réunion fictive, recréée à chaque lecture : le décompte part d'une minute.
    let makeModel: () -> AlertModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var run = 0
    @State private var playing = false
    @State private var model: AlertModel?
    @State private var aim: DemoAim?
    @State private var clicking = false
    @State private var shown = false
    @State private var joined = false

    var body: some View {
        VStack(spacing: 0) {
            DemoCaption(title: L10n.t("The alert"), playing: playing) { run += 1 }
            Spacer(minLength: 12)
            ZStack {
                // Taille réelle, sans marge : une carte agrandie ou réduite devient floue.
                AlertView(model: model ?? makeModel(), actions: AlertActions(join: { _ in }, snooze: { _ in }, dismiss: {}),
                          outerMargin: 0, isPreview: true)
                    .fixedSize()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .demoTarget("alert")
                    .opacity(shown ? 1 : 0)
                    .offset(x: shown ? 0 : 40)
                OpeningMeetingCard(spinning: playing)
                    .opacity(joined ? 1 : 0)
                    .scaleEffect(joined ? 1 : 0.95)
            }
            Spacer(minLength: 12)
        }
        .frame(maxHeight: .infinity)
        .demoPointer(aim: aim, clicking: clicking, visible: demoAnimated(reduceMotion) && playing)
        .task(id: run) { await play() }
    }

    /// La carte arrive, on clique sur « Rejoindre », la réunion s'ouvre.
    private func play() async {
        guard demoAnimated(reduceMotion) else { shown = true; return }
        playing = true
        defer { playing = false }
        do {
            shown = false; joined = false
            aim = nil
            try await demoPause(0.8)
            model = makeModel()
            withAnimation(.easeOut(duration: 0.35)) { shown = true }
            try await demoPause(1.3)
            // Le bouton « Rejoindre », en bas à droite de la carte.
            aim = DemoAim(id: "alert", unit: UnitPoint(x: 0.86, y: 0.8))
            try await demoPause(1)
            withAnimation(.easeOut(duration: 0.35)) { clicking = true }
            try await demoPause(0.3)
            clicking = false
            withAnimation(.easeIn(duration: 0.25)) { shown = false }
            aim = nil
            try await demoPause(0.3)
            withAnimation(.spring(duration: 0.45, bounce: 0.2)) { joined = true }
            try await demoPause(1.5)
        } catch {}
    }
}
