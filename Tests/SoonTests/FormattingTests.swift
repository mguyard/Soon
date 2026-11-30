import Foundation
import Testing
@testable import Soon

@Suite("Décompte")
struct CountdownFormatterTests {
    let start = Fixture.date("2026-12-01 14:30")

    @Test("Arrondi au-dessus : 30 s → 1 min, 59 s → 1 min, 60 s → 1 min, 61 s → 2 min",
          arguments: [(30.0, "1 min"), (59.0, "1 min"), (60.0, "1 min"), (61.0, "2 min"),
                      (3540.0, "59 min"), (3541.0, "1 h 00"), (3600.0, "1 h 00"), (3900.0, "1 h 05"),
                      (7510.0, "2 h 06")] as [(Double, String)])
    func roundsUp(secondsBefore: Double, expected: String) {
        let formatter = Fixture.formatter("en_GB")
        #expect(formatter.countdown(to: start, now: start.addingTimeInterval(-secondsBefore)).plainSpaces == expected)
    }

    @Test("« now » à l'heure de début et après")
    func nowAtStart() {
        #expect(Fixture.formatter("en_GB").countdown(to: start, now: start) == "now")
        #expect(Fixture.formatter("en_GB").countdown(to: start, now: start.addingTimeInterval(120)) == "now")
        #expect(Fixture.formatter("fr").countdown(to: start, now: start) == "maint.")
    }

    @Test("Français : unités traduites et espaces insécables")
    func french() {
        let formatter = Fixture.formatter("fr")
        let twelve = formatter.countdown(to: start, now: start.addingTimeInterval(-12 * 60))
        #expect(twelve == "12\u{00A0}min")
        #expect(formatter.duration(minutes: 65) == "1\u{00A0}h\u{00A0}05")
        #expect(formatter.remaining(until: start, now: start.addingTimeInterval(-18 * 60)).plainSpaces == "reste 18 min")
    }

    @Test("Temps restant en anglais")
    func remainingEnglish() {
        let formatter = Fixture.formatter("en_GB")
        #expect(formatter.remaining(until: start, now: start.addingTimeInterval(-18 * 60)).plainSpaces == "18 min left")
        #expect(formatter.remaining(until: start, now: start.addingTimeInterval(-20)).plainSpaces == "1 min left")
    }

    @Test("Heure selon la langue : 24 h en français et en anglais britannique, 12 h en anglais américain")
    func timeFollowsLocale() {
        #expect(Fixture.formatter("fr").time(start) == "14:30")
        #expect(Fixture.formatter("en_GB").time(start) == "14:30")
        #expect(Fixture.formatter("en_US").time(start).plainSpaces == "2:30 PM")
        #expect(Fixture.formatter("fr").range(start, start.addingTimeInterval(1800)) == "14:30–15:00")
    }

    @Test("Durée lue par VoiceOver")
    func spoken() {
        #expect(Fixture.formatter("en_GB").spoken(minutes: 12) == "12 minutes")
        #expect(Fixture.formatter("fr").spoken(minutes: 1) == "1 minute")
    }

    @Test("Chaque clé utilisée par le décompte est traduite en français")
    func frenchKeysExist() {
        for key in ["now", "%lld min", "%lld h %@", "%@ left", "Next: %@ at %@", "No more meetings today",
                    "1 meeting", "%lld meetings", "%lld in a row %@", "free %@"] {
            #expect(Fixture.french[key] != nil, "clé manquante : \(key)")
        }
    }
}

@Suite("Troncature des titres")
struct TextTruncationTests {
    @Test("Titre court inchangé")
    func short() {
        #expect(TextTruncation.truncate("Point hebdo", maxCharacters: 20) == "Point hebdo")
    }

    @Test("Titre long coupé avec …")
    func long() {
        let result = TextTruncation.truncate("Security steering committee", maxCharacters: 16)
        #expect(result == "Security steeri…")
        #expect(result.count == 16)
    }

    @Test("Ne coupe jamais un graphème (emoji composé, accent combiné)")
    func graphemes() {
        let family = "👨‍👩‍👧‍👦"
        let result = TextTruncation.truncate("Réunion " + family + family + " équipe", maxCharacters: 10)
        #expect(result == "Réunion " + family + "…")
        let combining = "e\u{301}te\u{301} 2026 plan" // « été » avec accents combinés
        #expect(TextTruncation.truncate(combining, maxCharacters: 3) == "e\u{301}t…")
    }

    @Test("Pas d'espace avant les points de suspension")
    func noTrailingSpace() {
        #expect(TextTruncation.truncate("Comité sécurité mensuel", maxCharacters: 8) == "Comité…")
    }
}

@Suite("Barre des menus")
struct StatusDisplayTests {
    let now = Fixture.date("2026-12-01 10:00")
    let english = Fixture.formatter("en_GB")

    func display(_ meetings: [Meeting], _ settings: StatusDisplaySettings = StatusDisplaySettings(), at date: Date? = nil) -> StatusDisplay {
        StatusDisplayBuilder.build(meetings: meetings, now: date ?? now, settings: settings, hasCalendarAccess: true, formatter: english)
    }

    @Test("Par défaut : le décompte seul, jamais le titre")
    func discreetByDefault() {
        let meeting = Fixture.meeting("Comité sécurité", "2026-12-01 10:12", "2026-12-01 11:00")
        let result = display([meeting])
        #expect(result.text?.plainSpaces == "12 min")
        #expect(result.text?.contains("Comité") == false)
        #expect(result.glyph == .upcoming)
        #expect(result.tooltip.hasPrefix("Next: Comité sécurité at 10:12 (Zoom)"))
        #expect(result.accessibilityLabel.contains("Comité sécurité"))
    }

    @Test("Décompte + titre tronqué")
    func withTitle() {
        let meeting = Fixture.meeting("Security steering committee", "2026-12-01 10:12", "2026-12-01 11:00")
        var settings = StatusDisplaySettings()
        settings.mode = .countdownTitle
        settings.titleLength = 16
        #expect(display([meeting], settings).text?.plainSpaces == "12 min · Security steeri…")
    }

    @Test("Heure de début, icône seule")
    func otherModes() {
        let meeting = Fixture.meeting("Point", "2026-12-01 14:30", "2026-12-01 15:00")
        var settings = StatusDisplaySettings()
        settings.mode = .startTime
        #expect(display([meeting], settings).text == "14:30")
        settings.mode = .iconOnly
        let iconOnly = display([meeting], settings)
        #expect(iconOnly.text == nil)
        #expect(iconOnly.showsGlyph)
    }

    @Test("« Afficher l'icône » désactivé : l'icône disparaît seulement si un texte la remplace")
    func hideIcon() {
        var settings = StatusDisplaySettings()
        settings.showIcon = false
        let meeting = Fixture.meeting("Point", "2026-12-01 10:30", "2026-12-01 11:00")
        #expect(display([meeting], settings).showsGlyph == false)
        #expect(display([], settings).showsGlyph == true)
    }

    @Test("Au-delà de la fenêtre d'anticipation : icône vide, pas de décompte")
    func lookahead() {
        let meeting = Fixture.meeting("Point", "2026-12-01 16:00", "2026-12-01 17:00")
        var settings = StatusDisplaySettings()
        settings.lookahead = 3 * 3600
        let result = display([meeting], settings)
        #expect(result.text == nil)
        #expect(result.glyph == .empty)
        settings.lookahead = 12 * 3600
        #expect(display([meeting], settings).text?.plainSpaces == "6 h 00")
    }

    @Test("Décompte limité aux réunions du jour : demain matin n'apparaît qu'à minuit")
    func lookaheadStopsAtMidnight() {
        let tomorrow = Fixture.meeting("Point", "2026-12-02 08:00", "2026-12-02 08:30")
        let late = display([tomorrow], at: Fixture.date("2026-12-01 22:00"))
        #expect(late.text == nil)
        #expect(late.glyph == .empty)
        #expect(display([tomorrow], at: Fixture.date("2026-12-02 00:00")).text?.plainSpaces == "8 h 00")
        // Juste avant minuit, une réunion qui commence dans 5 min reste affichée.
        let midnight = Fixture.meeting("Astreinte", "2026-12-02 00:02", "2026-12-02 00:30")
        #expect(display([midnight], at: Fixture.date("2026-12-01 23:58")).text?.plainSpaces == "4 min")
    }

    @Test("Temps restant pendant une réunion, si aucune ne commence dans 5 min")
    func remaining() {
        let current = Fixture.meeting("Atelier", "2026-12-01 09:30", "2026-12-01 10:18")
        var settings = StatusDisplaySettings()
        settings.showRemaining = true
        let result = display([current], settings)
        #expect(result.text?.plainSpaces == "18 min left")
        #expect(result.glyph == .live)
        // Une réunion qui commence dans 4 min passe avant.
        let next = Fixture.meeting("Client", "2026-12-01 10:04", "2026-12-01 11:00")
        let priority = display([current, next], settings)
        #expect(priority.text?.plainSpaces == "4 min")
        #expect(priority.glyph == .upcoming)
        // Sans le réglage : décompte vers la suivante.
        let later = Fixture.meeting("Client", "2026-12-01 10:30", "2026-12-01 11:00")
        #expect(display([current, later]).text?.plainSpaces == "30 min")
    }

    @Test("Réunion commencée il y a moins de 5 min : « now »")
    func justStarted() {
        let current = Fixture.meeting("Point", "2026-12-01 09:57", "2026-12-01 10:30")
        #expect(display([current]).text == "now")
        let older = Fixture.meeting("Point", "2026-12-01 09:50", "2026-12-01 10:30")
        #expect(display([older]).text == nil)
        #expect(display([older]).glyph == .upcoming)
    }

    @Test("Plus rien : icône vide et « No more meetings today »")
    func idle() {
        let past = Fixture.meeting("Point", "2026-12-01 08:00", "2026-12-01 09:00")
        let result = display([past])
        #expect(result.glyph == .empty)
        #expect(result.text == nil)
        #expect(result.tooltip == "No more meetings today")
    }

    @Test("Sans accès à Calendrier : icône d'avertissement")
    func noAccess() {
        let result = StatusDisplayBuilder.build(meetings: [], now: now, settings: StatusDisplaySettings(),
                                                hasCalendarAccess: false, formatter: english)
        #expect(result.glyph == .warning)
    }

    @Test("Bulle d'aide en français, avec le résumé du jour en deuxième ligne")
    func frenchTooltip() {
        let meeting = Fixture.meeting("Comité", "2026-12-01 14:30", "2026-12-01 15:00", link: Fixture.teamsLink)
        let result = StatusDisplayBuilder.build(meetings: [meeting], now: now, settings: StatusDisplaySettings(),
                                                hasCalendarAccess: true, formatter: Fixture.formatter("fr"),
                                                summaryLine: "1 réunion")
        #expect(result.tooltip == "Prochaine : Comité à 14:30 (Teams)\n1 réunion")
    }
}
