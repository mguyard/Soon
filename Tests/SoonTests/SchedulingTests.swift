import Foundation
import Testing
@testable import Soon

@Suite("Réunion en cours, prochaine, à rejoindre")
struct SchedulerTests {
    @Test("Réunions qui se chevauchent : la plus récemment commencée est « en cours »")
    func overlaps() {
        let a = Fixture.meeting("A", "2026-12-01 09:00", "2026-12-01 11:00")
        let b = Fixture.meeting("B", "2026-12-01 10:00", "2026-12-01 10:30")
        let now = Fixture.date("2026-12-01 10:10")
        #expect(Scheduler.current(in: [a, b], at: now)?.title == "B")
    }

    @Test("Prochaine : la plus proche, journées entières ignorées")
    func next() {
        let allDay = Fixture.meeting("Congés", "2026-12-01 00:00", "2026-12-02 00:00", allDay: true)
        let later = Fixture.meeting("Plus tard", "2026-12-01 15:00", "2026-12-01 16:00")
        let soon = Fixture.meeting("Bientôt", "2026-12-01 11:00", "2026-12-01 11:30")
        #expect(Scheduler.next(in: [allDay, later, soon], at: Fixture.date("2026-12-01 10:00"))?.title == "Bientôt")
    }

    @Test("À rejoindre : la suivante si elle commence dans 5 min, sinon l'actuelle si elle a un lien")
    func joinable() {
        let current = Fixture.meeting("Actuelle", "2026-12-01 10:00", "2026-12-01 11:00")
        let next = Fixture.meeting("Suivante", "2026-12-01 10:30", "2026-12-01 11:00")
        #expect(Scheduler.joinable(in: [current, next], at: Fixture.date("2026-12-01 10:10"))?.title == "Actuelle")
        #expect(Scheduler.joinable(in: [current, next], at: Fixture.date("2026-12-01 10:25"))?.title == "Suivante")
        let noLink = Fixture.meeting("Sans lien", "2026-12-01 10:00", "2026-12-01 11:00", link: nil)
        #expect(Scheduler.joinable(in: [noLink, next], at: Fixture.date("2026-12-01 10:10"))?.title == "Suivante")
    }

    @Test("Réunion qui passe minuit : en cours des deux côtés")
    func midnight() {
        let night = Fixture.meeting("Nuit", "2026-12-01 23:30", "2026-12-02 00:30")
        #expect(Scheduler.current(in: [night], at: Fixture.date("2026-12-02 00:10"))?.title == "Nuit")
        #expect(Scheduler.next(in: [night], at: Fixture.date("2026-12-01 23:00"))?.title == "Nuit")
    }

    @Test("Changement d'heure : le décompte reste juste (passage à l'heure d'été, 29 mars 2026)")
    func daylightSaving() {
        // À Paris, 2:00 devient 3:00 : de 1:30 à 3:30, il ne s'écoule qu'une heure.
        let meeting = Fixture.meeting("Point", "2026-03-29 03:30", "2026-03-29 04:00")
        let now = Fixture.date("2026-03-29 01:30")
        #expect(Fixture.formatter("en_GB").countdown(to: meeting.start, now: now).plainSpaces == "1 h 00")
    }

    @Test("Prochaine minute pleine")
    func minuteBoundary() {
        let next = Scheduler.nextMinuteBoundary(after: Fixture.date("2026-12-01 10:00:42"), calendar: Fixture.calendar)
        #expect(next == Fixture.date("2026-12-01 10:01"))
        let exact = Scheduler.nextMinuteBoundary(after: Fixture.date("2026-12-01 10:00"), calendar: Fixture.calendar)
        #expect(exact == Fixture.date("2026-12-01 10:01"))
        // À 10:00:59,4 : la minute suivante n'est pas sautée.
        let late = Scheduler.nextMinuteBoundary(after: Fixture.date("2026-12-01 10:00:59").addingTimeInterval(0.4), calendar: Fixture.calendar)
        #expect(late == Fixture.date("2026-12-01 10:01"))
    }
}

@Suite("Alertes")
struct AlertPlannerTests {
    let settings = AlertSettings()
    let meeting = Fixture.meeting("Comité", "2026-12-01 14:30", "2026-12-01 15:00")
    var memory: AlertMemory { AlertMemory() }

    @Test("Due une minute avant, pas avant")
    func leadTime() {
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: Fixture.date("2026-12-01 14:28")) == nil)
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: Fixture.date("2026-12-01 14:29"))?.meetings == [meeting])
        #expect(AlertPlanner.nextFireDate(meetings: [meeting], settings: settings, memory: memory, now: Fixture.date("2026-12-01 10:00")) == Fixture.date("2026-12-01 14:29"))
    }

    @Test("Jamais deux fois la même alerte")
    func shownOnce() {
        let now = Fixture.date("2026-12-01 14:29")
        let group = AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: now)!
        let shown = memory.markingShown(group)
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: shown, now: now.addingTimeInterval(30)) == nil)
        #expect(AlertPlanner.nextFireDate(meetings: [meeting], settings: settings, memory: shown, now: now) == nil)
        // Oubliée une fois toute alerte impossible (début + 5 min), pas avant.
        #expect(shown.pruning(at: Fixture.date("2026-12-01 14:34")).shownIDs == [meeting.id])
        #expect(shown.pruning(at: Fixture.date("2026-12-01 14:35")).shownIDs.isEmpty)
    }

    @Test("Sortie de veille : alerte montrée si la réunion a commencé il y a moins de 5 min")
    func wakeCatchUp() {
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: Fixture.date("2026-12-01 14:33")) != nil)
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: Fixture.date("2026-12-01 14:36")) == nil)
    }

    @Test("Report plafonné au début + 5 min")
    func snoozeLimit() {
        let group = AlertGroup(start: meeting.start, meetings: [meeting])
        #expect(AlertPlanner.snoozeDate(for: group, minutes: 2, now: Fixture.date("2026-12-01 14:29")) == Fixture.date("2026-12-01 14:31"))
        #expect(AlertPlanner.snoozeDate(for: group, minutes: 5, now: Fixture.date("2026-12-01 14:32")) == Fixture.date("2026-12-01 14:35"))
        #expect(AlertPlanner.snoozeDate(for: group, minutes: 1, now: Fixture.date("2026-12-01 14:35")) == nil)
    }

    @Test("Retrait réglé à 10 min : rattrapage et report jusqu'au début + 10 min")
    func removalTenMinutes() {
        var tenMinutes = settings
        tenMinutes.removalDelay = 10 * 60
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: tenMinutes, memory: memory, now: Fixture.date("2026-12-01 14:38")) != nil)
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: tenMinutes, memory: memory, now: Fixture.date("2026-12-01 14:40")) == nil)
        let group = AlertGroup(start: meeting.start, meetings: [meeting])
        #expect(AlertPlanner.snoozeDate(for: group, minutes: 5, now: Fixture.date("2026-12-01 14:37"), settings: tenMinutes) == Fixture.date("2026-12-01 14:40"))
        #expect(AlertPlanner.retention(for: tenMinutes) == 10 * 60)
    }

    @Test("Retrait « Jamais » : alerte possible jusqu'à la fin de la réunion, gardée en mémoire")
    func removalNever() {
        var never = settings
        never.removalDelay = nil
        // Réveil 20 min après le début, réunion pas finie : l'alerte s'affiche ; après la fin, non.
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: never, memory: memory, now: Fixture.date("2026-12-01 14:50")) != nil)
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: never, memory: memory, now: Fixture.date("2026-12-01 15:00")) == nil)
        // Report plafonné à la fin de la réunion.
        let group = AlertGroup(start: meeting.start, meetings: [meeting])
        #expect(AlertPlanner.snoozeDate(for: group, minutes: 5, now: Fixture.date("2026-12-01 14:57"), settings: never) == Fixture.date("2026-12-01 15:00"))
        // Montrée une fois : pas de retour une heure plus tard (mémoire gardée une journée).
        let shown = memory.markingShown(group)
        let pruned = shown.pruning(at: Fixture.date("2026-12-01 15:30"), retention: AlertPlanner.retention(for: never))
        #expect(pruned.shownIDs == [meeting.id])
    }

    @Test("Retrait toujours au plus tard à la fin de la réunion")
    func removalCappedAtEnd() {
        // Réunion de 25 min, retrait réglé à 30 min : retirée à la fin de la réunion.
        let short = Fixture.meeting("Point", "2026-12-01 14:30", "2026-12-01 14:55")
        var thirty = settings
        thirty.removalDelay = 30 * 60
        let group = AlertGroup(start: short.start, meetings: [short])
        #expect(AlertPlanner.removalDate(for: group, settings: thirty) == Fixture.date("2026-12-01 14:55"))
        #expect(AlertPlanner.dueGroup(meetings: [short], settings: thirty, memory: memory, now: Fixture.date("2026-12-01 14:56")) == nil)
        // « Jamais » : retirée elle aussi à la fin de la réunion.
        var never = settings
        never.removalDelay = nil
        #expect(AlertPlanner.removalDate(for: group, settings: never) == Fixture.date("2026-12-01 14:55"))
        // Délai par défaut (5 min) plus court que la réunion : retirée à début + 5 min.
        #expect(AlertPlanner.removalDate(for: group, settings: settings) == Fixture.date("2026-12-01 14:35"))
    }

    @Test("Après un report, l'alerte revient à l'heure dite")
    func snoozeReturns() {
        let now = Fixture.date("2026-12-01 14:29")
        let group = AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: memory, now: now)!
        let snoozed = memory.markingShown(group).snoozing(group, until: Fixture.date("2026-12-01 14:31"))
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: snoozed, now: Fixture.date("2026-12-01 14:30")) == nil)
        #expect(AlertPlanner.nextFireDate(meetings: [meeting], settings: settings, memory: snoozed, now: now) == Fixture.date("2026-12-01 14:31"))
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: settings, memory: snoozed, now: Fixture.date("2026-12-01 14:31")) != nil)
    }

    @Test("Réunions simultanées : une alerte par réunion, l'une après l'autre")
    func simultaneous() {
        let other = Fixture.meeting("Autre", "2026-12-01 14:30", "2026-12-01 15:30")
        let later = Fixture.meeting("Plus tard", "2026-12-01 14:45", "2026-12-01 15:30")
        let now = Fixture.date("2026-12-01 14:29")
        let meetings = [meeting, other, later]
        let first = AlertPlanner.dueGroup(meetings: meetings, settings: settings, memory: memory, now: now)!
        #expect(first.meetings.count == 1)
        let second = AlertPlanner.dueGroup(meetings: meetings, settings: settings, memory: memory.markingShown(first), now: now)!
        #expect(second.meetings.count == 1)
        #expect(Set((first.meetings + second.meetings).map(\.title)) == ["Autre", "Comité"])
        // « Plus tard » n'est pas encore due : rien d'autre.
        let both = memory.markingShown(first).markingShown(second)
        #expect(AlertPlanner.dueGroup(meetings: meetings, settings: settings, memory: both, now: now) == nil)
    }

    @Test("Calendrier sans alerte, alerte réservée aux visios, alertes désactivées")
    func settingsFilters() {
        let now = Fixture.date("2026-12-01 14:29")
        var custom = settings
        custom.disabledCalendarIDs = ["work"]
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: custom, memory: memory, now: now) == nil)
        custom = settings
        custom.onlyWithVideoLink = true
        let noLink = Fixture.meeting("Sans lien", "2026-12-01 14:30", "2026-12-01 15:00", link: nil)
        #expect(AlertPlanner.dueGroup(meetings: [noLink], settings: custom, memory: memory, now: now) == nil)
        custom = settings
        custom.enabled = false
        #expect(AlertPlanner.dueGroup(meetings: [meeting], settings: custom, memory: memory, now: now) == nil)
    }

    @Test("Réunion à 23:58 : l'alerte ne revient pas à minuit")
    func midnight() {
        let late = Fixture.meeting("Tard", "2026-12-01 23:58", "2026-12-02 00:30")
        let group = AlertPlanner.dueGroup(meetings: [late], settings: settings, memory: memory, now: Fixture.date("2026-12-01 23:57"))!
        let shown = memory.markingShown(group).pruning(at: Fixture.date("2026-12-02 00:00"))
        #expect(AlertPlanner.dueGroup(meetings: [late], settings: settings, memory: shown, now: Fixture.date("2026-12-02 00:00")) == nil)
    }

    @Test("Délai de 0 min : alerte à l'heure de début")
    func zeroLead() {
        var custom = settings
        custom.leadTime = 0
        #expect(AlertPlanner.nextFireDate(meetings: [meeting], settings: custom, memory: memory, now: Fixture.date("2026-12-01 14:00")) == meeting.start)
    }
}

@Suite("Concentration automatique")
struct FocusPlannerTests {
    let settings = FocusSettings(enabled: true, onlyWithVideoLink: true)

    @Test("Réunions qui s'enchaînent (≤ 2 min) : une seule période")
    func backToBack() {
        let meetings = [
            Fixture.meeting("A", "2026-12-01 10:00", "2026-12-01 10:30"),
            Fixture.meeting("B", "2026-12-01 10:32", "2026-12-01 11:00"),
            Fixture.meeting("C", "2026-12-01 11:10", "2026-12-01 11:30")
        ]
        let runs = FocusPlanner.runs(meetings, settings: settings)
        #expect(runs == [FocusRun(start: Fixture.date("2026-12-01 10:00"), end: Fixture.date("2026-12-01 11:00")),
                         FocusRun(start: Fixture.date("2026-12-01 11:10"), end: Fixture.date("2026-12-01 11:30"))])
        #expect(FocusPlanner.shouldBeActive(runs: runs, at: Fixture.date("2026-12-01 10:31")))
        #expect(!FocusPlanner.shouldBeActive(runs: runs, at: Fixture.date("2026-12-01 11:05")))
        #expect(FocusPlanner.nextTransition(runs: runs, after: Fixture.date("2026-12-01 10:15")) == Fixture.date("2026-12-01 11:00"))
    }

    @Test("Seulement les réunions avec un lien de visio (par défaut)")
    func videoOnly() {
        let meetings = [Fixture.meeting("Sans lien", "2026-12-01 10:00", "2026-12-01 10:30", link: nil)]
        #expect(FocusPlanner.runs(meetings, settings: settings).isEmpty)
        #expect(FocusPlanner.runs(meetings, settings: FocusSettings(enabled: true, onlyWithVideoLink: false)).count == 1)
        #expect(FocusPlanner.runs(meetings, settings: FocusSettings(enabled: false, onlyWithVideoLink: false)).isEmpty)
    }

    @Test("Réunion incluse dans une autre : la période garde la fin la plus tardive")
    func nested() {
        let meetings = [Fixture.meeting("Longue", "2026-12-01 10:00", "2026-12-01 12:00"),
                        Fixture.meeting("Courte", "2026-12-01 10:30", "2026-12-01 11:00")]
        #expect(FocusPlanner.runs(meetings, settings: settings) == [FocusRun(start: Fixture.date("2026-12-01 10:00"), end: Fixture.date("2026-12-01 12:00"))])
    }
}
