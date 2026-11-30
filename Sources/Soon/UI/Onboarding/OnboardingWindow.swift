import AppKit
import ServiceManagement
import SwiftUI

// Présentation de Soon, dans le style de Recto : au premier lancement, ou depuis Réglages ›
// Général. Une page par fonction, avec ses réglages essentiels (tous modifiables ensuite dans
// les réglages) : bienvenue, Calendrier, barre des menus, rejoindre, alerte, disponibilités,
// Concentration et Intelligence, puis prêt.
// Le contrôleur est créé à l'ouverture et libéré à la fermeture, fond animé compris.

// MARK: - État

@MainActor
@Observable
final class OnboardingModel {
    enum Page: Int, CaseIterable {
        case welcome, calendar, menuBar, join, alerts, availability, extras, ready

        var title: String {
            switch self {
            case .welcome: return L10n.t("Welcome to Soon")
            case .calendar: return L10n.t("Calendar Access")
            case .menuBar: return L10n.t("Menu Bar")
            case .join: return L10n.t("Join")
            case .alerts: return L10n.t("Alerts")
            case .availability: return L10n.t("Availability")
            case .extras: return L10n.t("Focus and Intelligence")
            case .ready: return L10n.t("Ready")
            }
        }
    }

    private(set) var page: Page = .welcome
    private(set) var movingForward = true
    private(set) var access = AppController.shared.calendarAccess
    private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled
    private(set) var calendars = AppController.shared.calendarService.calendars()
    let aiAvailability = AppleIntelligence.availability

    @ObservationIgnored var onFinish: () -> Void = {}
    @ObservationIgnored var onPageChange: (Page) -> Void = { _ in }

    func refresh() {
        let access = AppController.shared.calendarAccess
        let launchAtLogin = SMAppService.mainApp.status == .enabled
        if self.access != access { withAnimation { self.access = access } }
        if self.launchAtLogin != launchAtLogin { self.launchAtLogin = launchAtLogin }
        let calendars = AppController.shared.calendarService.calendars()
        if self.calendars != calendars { self.calendars = calendars }
    }

    func requestAccess() {
        if access == .notDetermined {
            Task {
                _ = await AppController.shared.calendarService.requestAccess()
                AppController.shared.refresh()
                refresh()
            }
        } else {
            AppController.openCalendarPrivacySettings()
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            Log.scheduler.error("Ouverture à la connexion : \(error.localizedDescription, privacy: .public)")
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    var nextTitle: String {
        switch page {
        case .welcome: return L10n.t("Get Started")
        case .calendar: return access == .granted ? L10n.t("Continue") : L10n.t("Later")
        case .ready: return L10n.t("Done")
        default: return L10n.t("Continue")
        }
    }

    func next() {
        guard let following = Page(rawValue: page.rawValue + 1) else {
            onFinish()
            return
        }
        go(to: following)
    }

    func back() {
        if let previous = Page(rawValue: page.rawValue - 1) { go(to: previous) }
    }

    func go(to target: Page) {
        guard target != page else { return }
        movingForward = target.rawValue > page.rawValue
        withAnimation(.smooth(duration: 0.4)) { page = target }
        onPageChange(target)
    }
}

// MARK: - Vue

struct OnboardingView: View {
    var model: OnboardingModel

    /// Largeur de la présentation de Recto ; hauteur ajustée à la page la plus remplie (Disponibilités).
    static let size = CGSize(width: 920, height: 580)
    static let titleBarHeight: CGFloat = 32
    static let footerHeight: CGFloat = 76
    /// Zone des pages, entre la barre de titre et le pied de page.
    static let contentHeight = size.height - titleBarHeight - 14 - footerHeight
    /// Fond animé (désactivé pour les captures hors écran, qui ne savent pas le rendre).
    @MainActor static var animatedBackground = true

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                // Hauteur fixe : le pied de page (points, boutons) est au même endroit sur chaque page.
                currentPage
                    .frame(maxWidth: .infinity, alignment: .top)
                    .frame(height: Self.contentHeight, alignment: .top)
                    .id(model.page)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(x: model.movingForward ? 40 : -40)),
                        removal: .opacity.combined(with: .offset(x: model.movingForward ? -40 : 40))
                    ))
                    .padding(.top, Self.titleBarHeight + 14)
                    .padding(.horizontal, 32)
                footer
                    .padding(.horizontal, 28)
                    .frame(height: Self.footerHeight)
            }
            titleBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { OnboardingWallpaper(animated: Self.animatedBackground) }
        .clipped()
        .ignoresSafeArea()
    }

    private var titleBar: some View {
        ZStack {
            Text(model.page.title).font(.headline).foregroundStyle(.secondary).contentTransition(.opacity)
            HStack {
                Spacer()
                Text(L10n.f("%lld of %lld", Int64(model.page.rawValue + 1), Int64(OnboardingModel.Page.allCases.count)))
                    .font(.callout.monospacedDigit()).foregroundStyle(.tertiary)
            }
        }
        .frame(height: Self.titleBarHeight)
        .padding(.horizontal, 16)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    private var currentPage: some View {
        OnboardingPageContent(page: model.page, model: model)
    }

    private var footer: some View {
        ZStack {
            HStack(spacing: 7) {
                ForEach(OnboardingModel.Page.allCases, id: \.self) { page in
                    Capsule()
                        .fill(page == model.page
                              ? AnyShapeStyle(LinearGradient(colors: TilePalette.indigo, startPoint: .leading, endPoint: .trailing))
                              : AnyShapeStyle(.quaternary))
                        .frame(width: page == model.page ? 24 : 8, height: 8)
                        .accessibilityHidden(true)
                }
            }
            .animation(.smooth, value: model.page)
            HStack(spacing: 10) {
                Spacer()
                Button(L10n.t("Back")) { model.back() }
                    .buttonStyle(.glass).controlSize(.large)
                    .disabled(model.page == .welcome)
                Button(model.nextTitle) { model.next() }
                    .buttonStyle(.glassProminent).controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
}

/// Contenu d'une page (aussi utilisé par les captures hors écran).
struct OnboardingPageContent: View {
    let page: OnboardingModel.Page
    var model: OnboardingModel

    var body: some View {
        switch page {
        case .welcome: WelcomePage()
        case .calendar: CalendarAccessPage(model: model)
        case .menuBar: MenuBarPage()
        case .join: JoinPage()
        case .alerts: AlertsPage()
        case .availability: AvailabilityPage(model: model)
        case .extras: ExtrasPage(model: model)
        case .ready: ReadyPage(model: model)
        }
    }
}

// MARK: - Fenêtre

@MainActor
final class OnboardingWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let model = OnboardingModel()
    var onClose: (() -> Void)?

    override init() {
        window = NSWindow(contentRect: NSRect(origin: .zero, size: OnboardingView.size),
                          styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init()
        window.title = OnboardingModel.Page.welcome.title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        let hosting = NSHostingView(rootView: OnboardingView(model: model))
        hosting.sizingOptions = []
        window.contentView = hosting
        window.center()
        window.delegate = self
        model.onFinish = { [weak self] in self?.window.close() }
        model.onPageChange = { [weak self] page in self?.window.title = page.title }
    }

    func show(page: OnboardingModel.Page = .welcome) {
        model.refresh()
        model.go(to: page)
        #if DEBUG
        // « --retina-screen » : fenêtre au centre d'un écran Retina (captures nettes pour la documentation).
        if CommandLine.arguments.contains("--retina-screen"),
           let screen = NSScreen.screens.first(where: { $0.backingScaleFactor >= 2 }) {
            let frame = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: frame.midX - window.frame.width / 2, y: frame.midY - window.frame.height / 2))
        }
        #endif
        AppController.shared.bringToFront(window)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        // Au retour des Réglages Système, l'accès à Calendrier a pu changer.
        DispatchQueue.main.async { [weak self] in
            if self?.model.access != AppController.shared.calendarAccess { AppController.shared.refresh() }
            self?.model.refresh()
        }
    }

    func windowWillClose(_ notification: Notification) {
        // Retire les vues tout de suite : le fond animé s'arrête avec elles.
        window.contentView = nil
        onClose?()
        AppController.shared.windowDidClose()
    }
}
