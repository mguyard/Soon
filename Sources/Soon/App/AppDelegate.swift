import AppKit
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        // Captures hors écran (développement) : l'app les enregistre puis se ferme.
        if Snapshots.runIfRequested() {
            NSApp.terminate(nil)
            return
        }
        #endif
        installMainMenu()
        AppController.shared.start()

        HotKeyCenter.shared.onPress = { action in
            AppController.shared.perform(action)
        }
        registerHotKeys()
        Preferences.shared.$shortcuts
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.registerHotKeys() }
            .store(in: &cancellables)

        // Nouvelle version ? Au lancement, si la recherche automatique est activée.
        UpdateChecker.shared.checkIfDue()

        #if DEBUG
        // Alerte d'essai au lancement (développement) : vérifier fenêtre, niveau et partage d'écran.
        if CommandLine.arguments.contains("--test-alert") {
            AppController.shared.showTestAlert()
            return
        }
        // Simulation d'alertes empilées (développement) : une réunion commencée, deux simultanées.
        if CommandLine.arguments.contains("--test-alerts") {
            AppController.shared.showSimulatedAlerts()
            return
        }
        // Réglages ouverts sur une section (développement) : « --settings calendars ».
        if let index = CommandLine.arguments.firstIndex(of: "--settings") {
            let name = index + 1 < CommandLine.arguments.count ? CommandLine.arguments[index + 1] : ""
            AppController.shared.openSettings(tab: SettingsTab(rawValue: name) ?? .general)
            return
        }
        // Présentation ouverte sur une page (développement) : « --onboarding 6 » pour la page 6.
        if let index = CommandLine.arguments.firstIndex(of: "--onboarding") {
            let number = index + 1 < CommandLine.arguments.count ? Int(CommandLine.arguments[index + 1]) ?? 1 : 1
            AppController.shared.openOnboarding(page: OnboardingModel.Page(rawValue: number - 1) ?? .welcome)
            return
        }
        #endif

        let preferences = Preferences.shared
        if !preferences.didOnboard {
            preferences.didOnboard = true
            AppController.shared.openOnboarding()
        } else if AppController.shared.calendarAccess == .notDetermined {
            AppController.shared.requestCalendarAccess()
        }
    }

    func registerHotKeys() {
        var map: [HotKeyAction: Shortcut] = [:]
        for action in HotKeyAction.allCases {
            if let shortcut = Preferences.shared.shortcut(for: action) { map[action] = shortcut }
        }
        HotKeyCenter.shared.register(map)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppController.shared.endFocusBeforeQuitting()
    }

    /// Une app sans menu visible a quand même besoin d'un menu Édition
    /// pour que ⌘C, ⌘V, ⌘Z et ⌘A fonctionnent dans les champs (comme dans Recto).
    private func installMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L10n.t("Settings…"), action: #selector(openSettingsAction), keyEquivalent: ",").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.t("Quit Soon"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: L10n.t("Edit"))
        edit.addItem(withTitle: L10n.t("Undo"), action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: L10n.t("Redo"), action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: L10n.t("Cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L10n.t("Copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L10n.t("Paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L10n.t("Select All"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: L10n.t("Window"))
        windowMenu.addItem(withTitle: L10n.t("Close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)

        NSApp.mainMenu = main
    }

    @objc private func openSettingsAction() {
        AppController.shared.openSettings()
    }
}
