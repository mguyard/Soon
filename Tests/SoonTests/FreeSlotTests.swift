import Foundation
import Testing
@testable import Soon

@Suite("Créneaux disponibles")
struct FreeSlotTests {
    // Mardi 1er décembre 2026, heure de Paris.
    let hours = WorkingHours(startMinutes: 9 * 60, endMinutes: 18 * 60, workdays: [2, 3, 4, 5, 6], lunch: 12 * 60..<13 * 60 + 30)

    func slots(_ meetings: [Meeting], now: String, search: SlotSearch = SlotSearch(), hours: WorkingHours? = nil) -> [DateInterval] {
        FreeSlotFinder.next(busy: FreeSlotFinder.busyIntervals(meetings, disabledCalendarIDs: []),
                            now: Fixture.date(now), workingHours: hours ?? self.hours, search: search, calendar: Fixture.calendar)
    }

    func slot(_ start: String, _ end: String) -> DateInterval {
        DateInterval(start: Fixture.date(start), end: Fixture.date(end))
    }

    @Test("Les trois prochains créneaux d'une heure, autour des réunions")
    func nextThree() {
        let result = slots([
            Fixture.meeting("A", "2026-12-01 09:00", "2026-12-01 10:15"),
            Fixture.meeting("B", "2026-12-01 11:30", "2026-12-01 12:00")
        ], now: "2026-12-01 07:00")
        // 10:30–11:30 libre ; 11:30 occupé ; pause 12:00–13:30.
        #expect(result == [slot("2026-12-01 10:30", "2026-12-01 11:30"),
                           slot("2026-12-01 13:30", "2026-12-01 14:30"),
                           slot("2026-12-01 14:30", "2026-12-01 15:30")])
    }

    @Test("Délai minimum : rien avant maintenant + 1 h")
    func notice() {
        let result = slots([], now: "2026-12-01 14:10")
        #expect(result.first == slot("2026-12-01 15:30", "2026-12-01 16:30"))
    }

    @Test("Pause déjeuner : jamais de créneau qui la chevauche")
    func lunch() {
        let result = slots([Fixture.meeting("A", "2026-12-01 09:00", "2026-12-01 11:30")], now: "2026-12-01 07:00",
                           search: SlotSearch(count: 1))
        // 11:30–12:30 chevaucherait la pause.
        #expect(result == [slot("2026-12-01 13:30", "2026-12-01 14:30")])
    }

    @Test("Week-end et jours non travaillés sautés")
    func weekend() {
        let result = slots([], now: "2026-12-04 17:30", search: SlotSearch(count: 1))
        // Vendredi trop tard, samedi et dimanche non travaillés : lundi 9:00.
        #expect(result == [slot("2026-12-07 09:00", "2026-12-07 10:00")])
    }

    @Test("Un créneau par jour au plus")
    func onePerDay() {
        let result = slots([], now: "2026-12-01 07:00", search: SlotSearch(spread: .day))
        #expect(result.map(\.start) == [Fixture.date("2026-12-01 09:00"), Fixture.date("2026-12-02 09:00"), Fixture.date("2026-12-03 09:00")])
    }

    @Test("Un créneau par demi-journée : le matin, puis après la pause")
    func onePerHalfDay() {
        let result = slots([Fixture.meeting("A", "2026-12-01 13:30", "2026-12-01 15:00")], now: "2026-12-01 07:00",
                           search: SlotSearch(spread: .halfDay))
        #expect(result == [slot("2026-12-01 09:00", "2026-12-01 10:00"),
                           slot("2026-12-01 15:00", "2026-12-01 16:00"),
                           slot("2026-12-02 09:00", "2026-12-02 10:00")])
    }

    @Test("Demi-journée sans pause déjeuner : coupure à midi")
    func halfDayWithoutLunch() {
        var noLunch = hours
        noLunch.lunch = nil
        let result = slots([], now: "2026-12-01 07:00", search: SlotSearch(spread: .halfDay), hours: noLunch)
        #expect(result.map(\.start) == [Fixture.date("2026-12-01 09:00"), Fixture.date("2026-12-01 12:00"), Fixture.date("2026-12-02 09:00")])
    }

    @Test("Marge avant et après les évènements")
    func buffer() {
        let result = slots([Fixture.meeting("A", "2026-12-01 09:00", "2026-12-01 10:00")], now: "2026-12-01 07:00",
                           search: SlotSearch(buffer: 15 * 60, count: 1))
        #expect(result == [slot("2026-12-01 10:30", "2026-12-01 11:30")])
    }

    @Test("Durée de 2 h : seule une plage assez longue convient")
    func longDuration() {
        let result = slots([Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 11:00")], now: "2026-12-01 07:00",
                           search: SlotSearch(duration: 2 * 3600, count: 1))
        #expect(result == [slot("2026-12-01 13:30", "2026-12-01 15:30")])
    }

    @Test("Évènements qui n'occupent pas le temps")
    func ignoredEvents() {
        let meetings = [
            Fixture.meeting("Refusée", "2026-12-01 09:00", "2026-12-01 12:00", status: .declined),
            Fixture.meeting("Disponible", "2026-12-01 09:00", "2026-12-01 12:00", availability: .free),
            Fixture.meeting("Anniversaire", "2026-12-01 00:00", "2026-12-02 00:00", allDay: true),
            Fixture.meeting("Autre calendrier", "2026-12-01 09:00", "2026-12-01 12:00", calendar: "perso")
        ]
        let busy = FreeSlotFinder.busyIntervals(meetings, disabledCalendarIDs: ["perso"])
        #expect(busy.isEmpty)
        let absent = Fixture.meeting("Congés", "2026-12-01 00:00", "2026-12-02 00:00", availability: .unavailable, allDay: true)
        #expect(FreeSlotFinder.blocksTime(absent, disabledCalendarIDs: []))
    }

    @Test("Aucun jour travaillé : aucun créneau")
    func noWorkdays() {
        var none = hours
        none.workdays = []
        #expect(slots([], now: "2026-12-01 07:00", hours: none).isEmpty)
    }

    @Test("Plages travaillées : la pause coupe la journée")
    func windows() {
        let windows = hours.windows(on: Fixture.date("2026-12-01 00:00"), calendar: Fixture.calendar)
        #expect(windows == [slot("2026-12-01 09:00", "2026-12-01 12:00"), slot("2026-12-01 13:30", "2026-12-01 18:00")])
        #expect(hours.windows(on: Fixture.date("2026-12-05 00:00"), calendar: Fixture.calendar).isEmpty)
    }

    @Test("Texte copié : date complète et horaire, en français")
    func copyText() {
        let text = FreeSlotFormatter.copyText([slot("2026-12-01 10:00", "2026-12-01 11:00"),
                                               slot("2026-12-02 14:30", "2026-12-02 15:30")],
                                              formatter: Fixture.formatter("fr"))
        #expect(text.plainSpaces == "• Mardi 1 décembre, 10:00–11:00\n• Mercredi 2 décembre, 14:30–15:30")
    }

    @Test("Jour dans le menu : aujourd'hui, demain, puis la date")
    func menuDay() {
        let formatter = Fixture.formatter("fr")
        let now = Fixture.date("2026-12-01 08:00")
        #expect(FreeSlotFormatter.menuDay(Fixture.date("2026-12-01 14:00"), now: now, formatter: formatter) == "Aujourd’hui")
        #expect(FreeSlotFormatter.menuDay(Fixture.date("2026-12-02 14:00"), now: now, formatter: formatter) == "Demain")
        #expect(FreeSlotFormatter.menuDay(Fixture.date("2026-12-03 14:00"), now: now, formatter: formatter).plainSpaces == "Jeu. 3 déc.")
    }
}
