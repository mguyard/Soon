import Foundation
import Testing
@testable import Soon

@Suite("Filtres")
struct EventFilterTests {
    let defaults = FilterSettings()

    @Test("Réglages par défaut : journées entières, refusées et « disponible » masquées")
    func defaultFilters() {
        #expect(!EventFilter.isIncluded(Fixture.meeting("Congés", "2026-12-01 00:00", "2026-12-02 00:00", allDay: true), settings: defaults))
        #expect(!EventFilter.isIncluded(Fixture.meeting("Refusée", "2026-12-01 10:00", "2026-12-01 11:00", status: .declined), settings: defaults))
        #expect(!EventFilter.isIncluded(Fixture.meeting("Libre", "2026-12-01 10:00", "2026-12-01 11:00", availability: .free), settings: defaults))
        #expect(EventFilter.isIncluded(Fixture.meeting("En attente", "2026-12-01 10:00", "2026-12-01 11:00", status: .pending), settings: defaults))
        #expect(EventFilter.isIncluded(Fixture.meeting("Peut-être", "2026-12-01 10:00", "2026-12-01 11:00", status: .tentative), settings: defaults))
        #expect(EventFilter.isIncluded(Fixture.meeting("Seul", "2026-12-01 10:00", "2026-12-01 11:00", attendees: 0), settings: defaults))
        #expect(EventFilter.isIncluded(Fixture.meeting("Sans lien", "2026-12-01 10:00", "2026-12-01 11:00", link: nil), settings: defaults))
    }

    @Test("Chaque filtre facultatif")
    func optionalFilters() {
        var settings = defaults
        settings.hidePending = true
        settings.hideTentative = true
        settings.hideWithoutAttendees = true
        settings.hideWithoutVideoLink = true
        #expect(!EventFilter.isIncluded(Fixture.meeting("En attente", "2026-12-01 10:00", "2026-12-01 11:00", status: .pending), settings: settings))
        #expect(!EventFilter.isIncluded(Fixture.meeting("Peut-être", "2026-12-01 10:00", "2026-12-01 11:00", status: .tentative), settings: settings))
        #expect(!EventFilter.isIncluded(Fixture.meeting("Seul", "2026-12-01 10:00", "2026-12-01 11:00", attendees: 0), settings: settings))
        #expect(!EventFilter.isIncluded(Fixture.meeting("Sans lien", "2026-12-01 10:00", "2026-12-01 11:00", link: nil), settings: settings))
        #expect(EventFilter.isIncluded(Fixture.meeting("Normale", "2026-12-01 10:00", "2026-12-01 11:00"), settings: settings))
    }

    @Test("Calendriers décochés")
    func calendars() {
        var settings = defaults
        settings.disabledCalendarIDs = ["perso"]
        #expect(!EventFilter.isIncluded(Fixture.meeting("Dentiste", "2026-12-01 10:00", "2026-12-01 11:00", calendar: "perso"), settings: settings))
        #expect(EventFilter.isIncluded(Fixture.meeting("Point", "2026-12-01 10:00", "2026-12-01 11:00", calendar: "work"), settings: settings))
    }

    @Test("Mots exclus : sans casse ni accents", arguments: ["Déjeuner client", "DEJEUNER", "Focus time", "ooo – vacances"])
    func keywords(title: String) {
        var settings = defaults
        settings.excludedKeywords = FilterSettings.keywords(from: " Lunch, déjeuner ,Focus, OOO ,, ")
        #expect(settings.excludedKeywords == ["Lunch", "déjeuner", "Focus", "OOO"])
        #expect(!EventFilter.isIncluded(Fixture.meeting(title, "2026-12-01 12:00", "2026-12-01 13:00"), settings: settings))
    }

    @Test("Mots exclus : un titre sans mot exclu reste")
    func keywordsKeep() {
        var settings = defaults
        settings.excludedKeywords = ["Lunch"]
        #expect(EventFilter.isIncluded(Fixture.meeting("Comité sécurité", "2026-12-01 12:00", "2026-12-01 13:00"), settings: settings))
    }
}

@Suite("Évènements sur plusieurs jours et raisons des filtres")
struct MultiDayTests {
    @Test("Un évènement de 24 h ou plus avec des heures s'affiche comme un évènement sur la journée")
    func multiDayTimed() {
        let congress = Fixture.meeting("Congrès", "2026-11-30 09:00", "2026-12-02 18:00", link: nil)
        let meeting = Fixture.meeting("Point", "2026-12-01 10:00", "2026-12-01 11:00")
        #expect(congress.showsAsAllDay)
        #expect(!meeting.showsAsAllDay)
        // Ni « en cours », ni décompte, ni alerte, ni Concentration : seule la réunion compte.
        #expect(Scheduler.timed([congress, meeting]).map(\.title) == ["Point"])
        #expect(Scheduler.current(in: [congress, meeting], at: Fixture.date("2026-12-01 09:30")) == nil)
        // Masqué avec « évènements sur la journée » ; il occupe toujours le temps des créneaux.
        #expect(EventFilter.exclusion(of: congress, settings: FilterSettings()) == .allDay)
        #expect(FreeSlotFinder.blocksTime(congress, disabledCalendarIDs: []))
    }

    @Test("Une journée « disponible » est masquée par le filtre « Disponible », même journées affichées")
    func freeAllDayReason() {
        var settings = FilterSettings()
        settings.hideAllDay = false
        let off = Fixture.meeting("OFF", "2026-12-01 00:00", "2026-12-02 00:00", availability: .free, allDay: true)
        #expect(EventFilter.exclusion(of: off, settings: settings) == .free)
        settings.hideFree = false
        #expect(EventFilter.exclusion(of: off, settings: settings) == nil)
    }
}

@Suite("Résumé du jour")
struct DaySummaryTests {
    let day = Fixture.date("2026-12-01 00:00")  // mardi
    let hours = WorkingHours()

    func summary(_ meetings: [Meeting], now: String = "2026-12-01 08:00") -> DaySummary {
        DaySummary.compute(meetings: meetings, day: day, now: Fixture.date(now), workingHours: hours, calendar: Fixture.calendar)
    }

    @Test("Temps en réunion : les chevauchements ne comptent qu'une fois")
    func overlappingIntervals() {
        let result = summary([
            Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 11:00"),
            Fixture.meeting("B", "2026-12-01 10:30", "2026-12-01 11:30"),
            Fixture.meeting("C", "2026-12-01 14:00", "2026-12-01 14:30")
        ])
        #expect(result.meetingCount == 3)
        #expect(result.busyTime == 2 * 3600)
    }

    @Test("Suite de réunions : 3 réunions séparées de 5 min au plus")
    func run() {
        let result = summary([
            Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 11:00"),
            Fixture.meeting("B", "2026-12-01 11:05", "2026-12-01 12:00"),
            Fixture.meeting("C", "2026-12-01 12:00", "2026-12-01 13:00"),
            Fixture.meeting("D", "2026-12-01 15:00", "2026-12-01 15:30")
        ])
        #expect(result.longestRun == DaySummary.Run(start: Fixture.date("2026-12-01 10:00"), end: Fixture.date("2026-12-01 13:00"), count: 3))
    }

    @Test("Deux réunions courtes à la suite : pas une « suite »")
    func shortRun() {
        let result = summary([Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 10:30"),
                              Fixture.meeting("B", "2026-12-01 10:30", "2026-12-01 11:00")])
        #expect(result.longestRun == nil)
        let long = summary([Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 11:00"),
                            Fixture.meeting("B", "2026-12-01 11:00", "2026-12-01 12:00")])
        #expect(long.longestRun?.count == 2)
    }

    @Test("Plus grand créneau libre dans les heures de travail")
    func freeSlot() {
        let result = summary([
            Fixture.meeting("A", "2026-12-01 09:00", "2026-12-01 12:00"),
            Fixture.meeting("B", "2026-12-01 13:00", "2026-12-01 15:00"),
            Fixture.meeting("C", "2026-12-01 16:00", "2026-12-01 18:00")
        ])
        #expect(result.largestFreeSlot == DateInterval(start: Fixture.date("2026-12-01 12:00"), end: Fixture.date("2026-12-01 13:00")))
    }

    @Test("Créneau libre à partir de maintenant, arrondi au quart d'heure")
    func freeSlotFromNow() {
        let result = summary([Fixture.meeting("A", "2026-12-01 16:00", "2026-12-01 17:00")], now: "2026-12-01 14:37")
        #expect(result.largestFreeSlot == DateInterval(start: Fixture.date("2026-12-01 14:45"), end: Fixture.date("2026-12-01 16:00")))
    }

    @Test("Heures de travail justes le jour du changement d'heure")
    func freeSlotDST() {
        // 29 mars 2026 : passage à l'heure d'été, une heure de moins dans la nuit.
        let result = DaySummary.compute(meetings: [], day: Fixture.date("2026-03-29 00:00"), now: Fixture.date("2026-03-29 00:00"),
                                        workingHours: WorkingHours(startMinutes: 540, endMinutes: 1080, workdays: Set(1...7)),
                                        calendar: Fixture.calendar)
        #expect(result.largestFreeSlot == DateInterval(start: Fixture.date("2026-03-29 09:00"), end: Fixture.date("2026-03-29 18:00")))
    }

    @Test("Pas de créneau libre le week-end ni après les heures de travail")
    func noFreeSlot() {
        let saturday = DaySummary.compute(meetings: [], day: Fixture.date("2026-12-05 00:00"), now: Fixture.date("2026-12-05 08:00"),
                                          workingHours: hours, calendar: Fixture.calendar)
        #expect(saturday.largestFreeSlot == nil)
        #expect(summary([], now: "2026-12-01 18:30").largestFreeSlot == nil)
    }

    @Test("Réunions d'autres jours ignorées, réunion à cheval sur minuit coupée à minuit")
    func otherDays() {
        let result = summary([
            Fixture.meeting("Hier", "2026-11-30 10:00", "2026-11-30 11:00"),
            Fixture.meeting("Nuit", "2026-12-01 23:00", "2026-12-02 01:00")
        ])
        #expect(result.meetingCount == 1)
        #expect(result.busyTime == 3600)
    }

    @Test("Phrase en anglais et en français")
    func phrasing() {
        let result = summary([
            Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 11:00"),
            Fixture.meeting("B", "2026-12-01 11:00", "2026-12-01 12:00"),
            Fixture.meeting("C", "2026-12-01 12:00", "2026-12-01 13:00"),
            Fixture.meeting("D", "2026-12-01 13:00", "2026-12-01 13:30"),
            Fixture.meeting("E", "2026-12-01 16:00", "2026-12-01 17:00"),
            Fixture.meeting("F", "2026-12-01 17:00", "2026-12-01 18:00")
        ])
        #expect(DaySummaryFormatter.text(result, formatter: Fixture.formatter("en_GB")).plainSpaces
                == "6 meetings · 5 h 30 · 4 in a row 10:00–13:30 · free 13:30–16:00")
        #expect(DaySummaryFormatter.text(result, formatter: Fixture.formatter("fr")).plainSpaces
                == "6 réunions · 5 h 30 · 4 d'affilée 10:00–13:30 · libre 13:30–16:00")
    }

    @Test("Aucune réunion")
    func empty() {
        #expect(DaySummaryFormatter.text(summary([], now: "2026-12-01 18:30"), formatter: Fixture.formatter("en_GB")) == "No meetings today")
        #expect(DaySummaryFormatter.text(summary([Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 10:30")]),
                                         formatter: Fixture.formatter("en_GB")).plainSpaces.hasPrefix("1 meeting · 30 min"))
    }
}
