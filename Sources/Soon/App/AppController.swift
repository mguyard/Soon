import AppKit
import Combine
import ServiceManagement

/// Point central de Soon : lit Calendrier, calcule l'affichage, déclenche alertes et Concentration,
/// ouvre les fenêtres. Au repos, rien ne tourne sauf un minuteur calé sur la minute suivante et un
/// minuteur ponctuel pour la prochaine alerte ou le prochain changement de Concentration.
@MainActor
final class AppController: ObservableObject {
    static let shared = AppController()

    let preferences = Preferences.shared
    let calendarService = CalendarService()
    private let aiQueue = AILinkQueue()
    private(set) var statusItem: StatusItemController?

    /// Réunions d'aujourd'hui et de demain, toutes (avec les liens trouvés par Apple Intelligence).
    private(set) var meetings: [Meeting] = []
    /// Les mêmes, filtrées selon les réglages : c'est ce que voit l'utilisateur.
    private(set) var filtered: [Meeting] = []
    private(set) var summaryText: String?
    /// Dernière erreur d'un raccourci de Concentration (affichée une fois dans les réglages).
    @Published var focusError: String?

    private var naturalSummaries: [String: String] = [:]
    private var summaryTask: Task<Void, Never>?
    private var minuteTimer: Timer?
    private var eventTimer: Timer?
    private var alertMemory = AlertMemory()
    /// Alertes affichées, empilées en haut à droite.
    private let alertStack = AlertStack()
    private var focusTask: Task<Void, Never>?
    private var refreshScheduled = false
    private var lastAccess: CalendarService.Access?
    private var cancellables = Set<AnyCancellable>()
    private var settingsWindow: SettingsWindowController?
    private var onboardingWindow: OnboardingWindowController?

    var formatter: CountdownFormatter { CountdownFormatter() }
    var calendarAccess: CalendarService.Access { calendarService.access }

    private init() {}

    func start() {
        let item = StatusItemController()
        item.buildMenu = { [weak self] menu in self?.buildMenu(menu) }
        statusItem = item
        calendarService.onChange = { [weak self] in self?.refresh() }
        aiQueue.onResult = { [weak self] in
            self?.applyCachedLinks()
            self?.recompute()
        }
        observeSystem()
        preferences.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.scheduleRefresh() }
            .store(in: &cancellables)
        refresh()
    }

    // MARK: - Données

    /// Relit Calendrier (aujourd'hui et demain, une seule requête), puis recalcule.
    func refresh() {
        lastAccess = calendarAccess
        guard calendarAccess == .granted else {
            meetings = []
            recompute()
            return
        }
        preferences.syncCalendars(calendarService.calendars().map(\.id))
        let now = Date()
        let start = Calendar.current.startOfDay(for: now)
        let end = Calendar.current.date(byAdding: .day, value: 2, to: start) ?? start.addingTimeInterval(2 * 86_400)
        meetings = calendarService.meetings(from: start, to: end)
        applyCachedLinks()
        recompute()
        if preferences.aiLinksEnabled && AppleIntelligence.availability.isAvailable {
            var settings = preferences.filterSettings
            settings.hideWithoutVideoLink = false
            aiQueue.enqueue(EventFilter.apply(meetings, settings: settings), now: now)
        } else {
            aiQueue.cancel()
        }
    }

    /// Plusieurs réglages changent souvent d'un coup (curseur) : un seul rafraîchissement.
    private func scheduleRefresh() {
        guard !refreshScheduled else { return }
        refreshScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.refreshScheduled = false
            self?.refresh()
        }
    }

    private func applyCachedLinks() {
        guard preferences.aiLinksEnabled else { return }
        meetings = meetings.map { meeting in
            guard meeting.link == nil, let link = aiQueue.cachedLink(for: meeting) else { return meeting }
            return meeting.with(link: link)
        }
    }

    /// Recalcule tout ce qui dépend de l'heure : affichage, alertes, Concentration, minuteurs.
    func recompute() {
        // Accès à Calendrier accordé (ou retiré) dans Réglages Système pendant que Soon tourne :
        // EventKit ne prévient pas toujours, on relit Calendrier.
        if calendarAccess != lastAccess {
            lastAccess = calendarAccess
            refresh()
            return
        }
        let now = Date()
        filtered = EventFilter.apply(meetings, settings: preferences.filterSettings)
        updateSummary(now: now)
        updateStatusItem(now: now)
        evaluateAlerts(now: now)
        evaluateFocus(now: now)
        scheduleTimers(now: now)
    }

    private func updateStatusItem(now: Date) {
        let display = StatusDisplayBuilder.build(
            meetings: filtered, now: now, settings: preferences.displaySettings,
            hasCalendarAccess: calendarAccess == .granted, formatter: formatter,
            summaryLine: preferences.showSummary ? summaryText : nil)
        statusItem?.apply(display)
    }

    // MARK: - Résumé du jour

    private func updateSummary(now: Date) {
        guard preferences.showSummary, calendarAccess == .granted else {
            summaryText = nil
            return
        }
        let summary = DaySummary.compute(meetings: filtered, day: now, now: now, workingHours: preferences.workingHours)
        let template = DaySummaryFormatter.text(summary, formatter: formatter)
        guard preferences.naturalSummary, AppleIntelligence.availability.isAvailable else {
            summaryText = template
            return
        }
        if let phrase = naturalSummaries[template] {
            summaryText = phrase
            return
        }
        // En attendant la phrase (ou si elle échoue), le modèle de phrase par défaut.
        summaryText = template
        guard summaryTask == nil else { return }
        summaryTask = Task(priority: .utility) { [weak self] in
            let phrase = await DaySummaryPhraser.phrase(stats: template, language: AppleIntelligence.interfaceLanguage)
            guard let self else { return }
            self.summaryTask = nil
            // Seule la dernière phrase est gardée : la mémoire ne grossit pas.
            self.naturalSummaries = [template: phrase ?? template]
            self.updateSummary(now: Date())
            self.updateStatusItem(now: Date())
        }
    }

    // MARK: - Minuteurs

    private func scheduleTimers(now: Date) {
        minuteTimer?.invalidate()
        minuteTimer = makeTimer(at: Scheduler.nextMinuteBoundary(after: now), tolerance: 1)

        eventTimer?.invalidate()
        eventTimer = nil
        let dates = [
            AlertPlanner.nextFireDate(meetings: filtered, settings: preferences.alertSettings, memory: alertMemory, now: now),
            FocusPlanner.nextTransition(runs: FocusPlanner.runs(filtered, settings: preferences.focusSettings), after: now),
            Scheduler.nextDisplayChange(in: filtered, after: now)
        ].compactMap { $0 }
        if let next = dates.min() {
            eventTimer = makeTimer(at: next, tolerance: 0.5)
        }
    }

    private func makeTimer(at date: Date, tolerance: TimeInterval) -> Timer {
        let timer = Timer(fire: date, interval: 0, repeats: false) { _ in
            MainActor.assumeIsolated { AppController.shared.recompute() }
        }
        timer.tolerance = tolerance
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    private func observeSystem() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { AppController.shared.refresh() }
        }
        let center = NotificationCenter.default
        for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange, .NSCalendarDayChanged] {
            center.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { AppController.shared.refresh() }
            }
        }
    }

    // MARK: - Alertes

    /// Chaque alerte due a sa carte, même si d'autres sont déjà affichées : une alerte laissée
    /// sans réponse ne retarde jamais celle de la réunion suivante.
    private func evaluateAlerts(now: Date) {
        alertMemory = alertMemory.pruning(at: now, retention: AlertPlanner.retention(for: preferences.alertSettings))
        while let group = AlertPlanner.dueGroup(meetings: filtered, settings: preferences.alertSettings, memory: alertMemory, now: now) {
            alertMemory = alertMemory.markingShown(group)
            showAlert(group)
        }
    }

    /// Référence faible vers une carte, pour ses propres actions (sans cycle de rétention).
    private final class CardReference {
        weak var card: AlertWindowController?
    }

    private func showAlert(_ group: AlertGroup) {
        let reference = CardReference()
        let card = AlertWindowController(group: group, actions: AlertActions(
            join: { [weak self] meeting in
                self?.closeAlert(reference.card)
                MeetingJoiner.join(meeting)
            },
            snooze: { [weak self] minutes in
                guard let self else { return }
                if let date = AlertPlanner.snoozeDate(for: group, minutes: minutes, now: Date(), settings: self.preferences.alertSettings) {
                    self.alertMemory = self.alertMemory.snoozing(group, until: date)
                }
                self.closeAlert(reference.card)
            },
            dismiss: { [weak self] in self?.closeAlert(reference.card) }
        ))
        reference.card = card
        alertStack.show(card)
    }

    private func closeAlert(_ card: AlertWindowController?) {
        if let card { alertStack.close(card) }
        recompute()
    }

    /// Alerte d'essai (Réglages › Alertes, présentation) : toujours des réunions fictives, jamais
    /// de vraies (pas de titre réel affiché, ni de vraie réunion rejointe par erreur). Deux cartes,
    /// la seconde quelques secondes après, pour montrer comment elles s'empilent.
    func showTestAlert() {
        let now = Date()
        showSampleCard([Self.sampleMeeting(L10n.t("Test meeting"), start: now.addingTimeInterval(60), minutes: 30, provider: .teams)])
        testAlertTask?.cancel()
        testAlertTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(Self.testAlertInterval))
            guard !Task.isCancelled else { return }
            self?.showSampleCard([Self.sampleMeeting(L10n.t("Second test meeting"), start: Date().addingTimeInterval(90), minutes: 45,
                                                     provider: .zoom, color: RGBColor(red: 0.95, green: 0.55, blue: 0.2))])
        }
    }

    /// Intervalle entre les deux cartes de l'alerte d'essai.
    static let testAlertInterval: Double = 4
    private var testAlertTask: Task<Void, Never>?

    #if DEBUG
    /// Simulation (développement) : une réunion commencée il y a 2 min et laissée sans réponse,
    /// puis deux réunions qui commencent dans une minute, chacune sa carte.
    func showSimulatedAlerts() {
        let now = Date()
        showSampleCard([Self.sampleMeeting(L10n.t("Security steering committee"), start: now.addingTimeInterval(-125), minutes: 30,
                                           provider: .teams, color: RGBColor(red: 0.3, green: 0.75, blue: 0.45))])
        showSampleCard([Self.sampleMeeting(L10n.t("Weekly team sync"), start: now.addingTimeInterval(60), minutes: 30, provider: .teams)])
        showSampleCard([Self.sampleMeeting(L10n.t("Customer workshop"), start: now.addingTimeInterval(60), minutes: 45, provider: .zoom,
                                           color: RGBColor(red: 0.95, green: 0.55, blue: 0.2))])
    }
    #endif

    /// Carte d'exemple : ses boutons la ferment, sans rien ouvrir.
    private func showSampleCard(_ meetings: [Meeting]) {
        guard let start = meetings.first?.start else { return }
        let reference = CardReference()
        let card = AlertWindowController(group: AlertGroup(start: start, meetings: meetings), actions: AlertActions(
            join: { [weak self] _ in self?.closeAlert(reference.card) },
            snooze: { [weak self] _ in self?.closeAlert(reference.card) },
            dismiss: { [weak self] in self?.closeAlert(reference.card) }
        ))
        reference.card = card
        alertStack.show(card)
    }

    private static func sampleMeeting(_ title: String, start: Date, minutes: Int, provider: MeetingProvider,
                                      color: RGBColor = RGBColor(red: 0.31, green: 0.48, blue: 0.94)) -> Meeting {
        Meeting(id: "sample-\(title)-\(start.timeIntervalSince1970)", eventIdentifier: nil, title: title,
                start: start, end: start.addingTimeInterval(TimeInterval(minutes * 60)), isAllDay: false,
                calendarID: "", calendarTitle: "", calendarColor: color, participationStatus: .accepted,
                attendeeCount: 4, availability: .busy, url: nil, location: nil, notes: nil, lastModified: nil,
                link: MeetingLink(provider: provider, webURL: URL(string: provider == .zoom ? "https://zoom.us/" : "https://teams.microsoft.com/")!,
                                  source: .notes))
    }

    // MARK: - Concentration

    /// Concentration activée par Soon. Enregistrée : après un arrêt en pleine réunion (fin de
    /// session, plantage), le raccourci de fin est lancé au lancement suivant.
    private var focusActive: Bool {
        get { UserDefaults.standard.bool(forKey: "focusActive") }
        set { UserDefaults.standard.set(newValue, forKey: "focusActive") }
    }

    private func evaluateFocus(now: Date) {
        let settings = preferences.focusSettings
        guard settings.enabled else {
            // Fonction désactivée pendant une réunion : on rend la main proprement.
            if focusActive {
                focusActive = false
                runFocusShortcut(preferences.focusEndShortcut)
            }
            return
        }
        let runs = FocusPlanner.runs(filtered, settings: settings)
        let desired = FocusPlanner.shouldBeActive(runs: runs, at: now)
        guard desired != focusActive else { return }
        focusActive = desired
        runFocusShortcut(desired ? preferences.focusStartShortcut : preferences.focusEndShortcut)
    }

    /// Les raccourcis s'exécutent l'un après l'autre : un « fin » lancé juste après un « début »
    /// (réunion annulée) ne peut pas finir avant lui.
    func runFocusShortcut(_ name: String) {
        guard !name.isEmpty else { return }
        Log.focus.info("Raccourci de Concentration lancé")
        let previous = focusTask
        focusTask = Task { [weak self] in
            await previous?.value
            do {
                try await FocusAutomation.run(name)
            } catch {
                Log.focus.error("Raccourci de Concentration : \(error.localizedDescription, privacy: .private)")
                self?.focusError = L10n.f("Shortcut \u{201C}%@\u{201D}: %@", name, error.localizedDescription)
            }
        }
    }

    /// À la fermeture de Soon en pleine réunion : le raccourci de fin est lancé sans attendre
    /// (il continue après la fermeture de l'app).
    func endFocusBeforeQuitting() {
        guard focusActive, preferences.focusEnabled, !preferences.focusEndShortcut.isEmpty else { return }
        focusActive = false
        FocusAutomation.launchDetached(preferences.focusEndShortcut)
    }

    // MARK: - Rejoindre

    func perform(_ action: HotKeyAction) {
        switch action {
        case .join: joinNextMeeting()
        case .openMenu: statusItem?.openMenu()
        case .copySlots: copySlots(freeSlots())
        }
    }

    /// Raccourci global : rejoint la réunion « à rejoindre », ou le signale s'il n'y en a pas.
    func joinNextMeeting() {
        guard let meeting = Scheduler.joinable(in: filtered, at: Date()), meeting.link != nil else {
            NSSound.beep()
            statusItem?.showHUD(L10n.t("No meeting to join"))
            return
        }
        MeetingJoiner.join(meeting)
    }

    func requestCalendarAccess() {
        if calendarAccess == .notDetermined {
            Task {
                _ = await calendarService.requestAccess()
                refresh()
            }
        } else {
            Self.openCalendarPrivacySettings()
        }
    }

    static func openCalendarPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Menu

    private func buildMenu(_ menu: NSMenu) {
        UpdateChecker.shared.checkIfDue()
        if calendarAccess != lastAccess { refresh() }
        let context = AgendaContext(
            meetings: filtered, now: Date(), formatter: formatter, access: calendarAccess,
            summary: preferences.showSummary ? summaryText : nil,
            showPast: preferences.showPast, showTomorrow: preferences.showTomorrow,
            update: UpdateChecker.shared.available,
            showDiagnostics: NSEvent.modifierFlags.contains(.option),
            join: { MeetingJoiner.join($0) },
            openInCalendar: { MeetingJoiner.openInCalendar($0) },
            requestAccess: { [weak self] in self?.requestCalendarAccess() },
            openSettings: { [weak self] in self?.openSettings() },
            copyDiagnostics: { [weak self] in self?.copyDiagnostics() },
            slotMinutes: preferences.slotDurationMinutes,
            freeSlots: { [weak self] in self?.freeSlots() ?? [] },
            copySlots: { [weak self] in self?.copySlots($0) },
            openAvailability: { [weak self] in self?.openSettings(tab: .availability) },
            openAbout: { [weak self] in self?.openSettings(tab: .about) },
            calendarAccounts: Dictionary(calendarService.calendars().map { ($0.id, $0.accountTitle) }, uniquingKeysWith: { first, _ in first }))
        AgendaMenuBuilder.build(menu, context: context)
    }

    /// Diagnostic sans aucun contenu de réunion (⌥ en ouvrant le menu).
    // MARK: - Créneaux disponibles

    /// Prochains créneaux disponibles. Calculés à la demande (ouverture du sous-menu, raccourci) :
    /// deux semaines de Calendrier lues sans détection de liens, aucun minuteur.
    func freeSlots(now: Date = Date()) -> [DateInterval] {
        guard calendarAccess == .granted else { return [] }
        let calendar = formatter.calendar
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: FreeSlotFinder.searchDays + 1, to: start)
            ?? start.addingTimeInterval(TimeInterval(FreeSlotFinder.searchDays + 1) * 86_400)
        let events = calendarService.meetings(from: start, to: end, detectLinks: false)
        let busy = FreeSlotFinder.busyIntervals(events, disabledCalendarIDs: preferences.disabledCalendarIDs)
        return FreeSlotFinder.next(busy: busy, now: now, workingHours: preferences.workingHours,
                                   search: preferences.slotSearch, calendar: calendar)
    }

    /// Copie les créneaux (une ligne chacun) et le confirme sous l'icône.
    func copySlots(_ slots: [DateInterval]) {
        guard !slots.isEmpty else {
            NSSound.beep()
            statusItem?.showHUD(L10n.t("No available slot in the next two weeks"))
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(FreeSlotFormatter.copyText(slots, formatter: formatter), forType: .string)
        statusItem?.showHUD(slots.count == 1 ? L10n.t("1 slot copied") : L10n.f("%lld slots copied", Int64(slots.count)),
                            symbol: "doc.on.clipboard")
    }

    func copyDiagnostics() {
        let info = ProcessInfo.processInfo
        let calendars = calendarService.calendars()
        let today = Scheduler.dayBounds(of: Date())
        let todayCount = filtered.filter { $0.start >= today.start && $0.start < today.end }.count
        let ai: String
        switch AppleIntelligence.availability {
        case .available: ai = "available"
        case .unavailable(let reason): ai = "unavailable (\(reason))"
        }
        let lines = [
            "\(StatusItemController.appName) \(UpdateChecker.currentVersion) (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"))",
            "macOS \(info.operatingSystemVersionString)",
            "Calendar access: \(calendarAccess)",
            "Calendars: \(calendars.count) (\(calendars.filter { !preferences.disabledCalendarIDs.contains($0.id) }.count) enabled)",
            "Filtered events today: \(todayCount)",
            "Apple Intelligence: \(ai)",
            "Display: \(preferences.displayMode.rawValue), alerts: \(preferences.alertsEnabled), focus: \(preferences.focusEnabled)"
        ]
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
        statusItem?.showHUD(L10n.t("Diagnostics copied"), symbol: "doc.on.clipboard")
    }

    // MARK: - Fenêtres (comme dans Recto)

    func openSettings(tab: SettingsTab = .general) {
        if settingsWindow == nil {
            let controller = SettingsWindowController()
            controller.onClose = { [weak self] in self?.settingsWindow = nil }
            settingsWindow = controller
        }
        settingsWindow?.show(tab: tab)
    }

    func openOnboarding(page: OnboardingModel.Page = .welcome) {
        if onboardingWindow == nil {
            let controller = OnboardingWindowController()
            controller.onClose = { [weak self] in self?.onboardingWindow = nil }
            onboardingWindow = controller
        }
        onboardingWindow?.show(page: page)
    }

    func bringToFront(_ window: NSWindow) {
        if NSApp.activationPolicy() != .regular {
            NSApp.setActivationPolicy(.regular)
        }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // macOS peut refuser l'activation (activation coopérative) : la fenêtre passe quand même devant.
        window.orderFrontRegardless()
    }

    func windowDidClose() {
        DispatchQueue.main.async {
            let visible = NSApp.windows.contains { window in
                window.isVisible && window.canBecomeKey && !(window is NSPanel)
                    && !window.className.contains("StatusBar") && !window.className.contains("Popover")
            }
            if !visible {
                // Plus aucune fenêtre : retour à la seule icône de la barre des menus.
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}
