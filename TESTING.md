# Manual tests

What `swift test` can't check: the real app, on a real Mac. Go through the items touched by a change before opening a pull request, and through the whole list before a release.

Tip: **Settings › Alerts › Show a Test Alert** shows the alert at any time. In Calendar, create test events a few minutes ahead, with a fictitious meeting link in the notes.

## Menu bar

- [ ] **Default display**: with an event in 12 minutes, the menu bar shows `12 min` and never the title. Hovering the icon shows `Next: <title> at <time> (<service>)` and the daily summary.
- [ ] **The four modes** (Settings › Menu Bar › Display): the menu bar changes as soon as the setting changes, and the preview in Settings matches.
- [ ] **Stable width**: watch the item while the minutes go down (or in **Start time** mode across hours): it doesn't move.
- [ ] **Notch MacBook with a crowded menu bar**: in **Countdown only** mode, the item stays visible next to the notch; in **Countdown and title**, a shorter title length helps.
- [ ] **Time remaining**: with **During a meeting, show the time remaining** on, during a meeting the item shows `18 min left` with the filled card icon; when the next meeting starts within 5 minutes, it shows the countdown to it instead.
- [ ] **Empty state**: with no meeting left in the countdown window, the icon shows the card without a bar and no text.

## Calendar access

- [ ] **Welcome tour**: on a first launch (or Settings › General › Welcome tour), the eight pages follow one another; after allowing Calendar, the calendars appear on page 2 and unchecking one hides its events; settings changed in the tour (display, shortcut, alert, working hours, lunch break, meeting length, Focus, summary, open at login) show up in Settings; on page 6 the slots update when the working hours change; **Show a Test Alert** on page 5 shows a card for a fictitious meeting. The demos (pages 1, 3, 4, 5 and 6) play once when the page opens (a pointer clicks and the element appears), stop on their final state, and **Replay** plays them again; with **Reduce motion**, they show their final state, without the pointer or **Replay**. The Back and Continue buttons stay at the same place on every page. Page 3 lists the four menu bar icons and their meaning.
- [ ] **Denied then granted**: refuse access during the welcome tour. The icon shows an exclamation mark and the menu offers **Open System Settings**. Allow Soon in System Settings › Privacy & Security › Calendars, come back to Soon's Settings window: the countdown appears without relaunching.
- [ ] **Calendars and filters**: uncheck a calendar, turn a filter on or off, add a title to exclude: the menu bar, the agenda and the alerts follow.
- [ ] **New calendar**: add a calendar in Calendar; it is used right away (or not, with **Enable new calendars automatically** off).

## Joining

- [ ] **Teams, app installed**: joining a Teams meeting (`teams.microsoft.com/l/meetup-join/…`) opens the Teams app directly, without a browser tab.
- [ ] **Zoom with password**: the Zoom app opens the meeting without asking for the password.
- [ ] **Webex installed vs not**: with the Webex app, the meeting opens in it; without it, in the browser.
- [ ] **Native apps off**: with **Open in the native app when available** off, every meeting opens in the browser chosen in **Open web meetings in**.
- [ ] **No link**: a meeting without a link opens in Calendar, from the menu and from the alert.
- [ ] **Shortcut**: **⌃⌥J** joins the next meeting (within 5 minutes) or the current one; with nothing to join, a beep and **No meeting to join** under the icon, gone after 2 seconds.
- [ ] **⌥-click** on a meeting in the menu opens it in Calendar.
- [ ] **Multi-day events**: an all-day event over several days shows under **All Day** on each day; an event of 24 hours or more with times (Monday 9:00 to Wednesday 18:00) shows there too, never as **In Progress**, and triggers neither alert nor Focus.
- [ ] **Calendar colors**: each meeting of the menu starts with a dot in its calendar's color (the color set in Calendar), also visible when the row is highlighted; hovering the row shows the calendar and its account ("Calendar: Work (Exchange)"), and the full title only when the row truncates it.
- [ ] **Accounts**: in Settings › Calendars, Settings › Alerts and page 2 of the welcome tour, accounts and calendars are sorted alphabetically (iCloud among the others), and the generic accounts are translated (Other → Autres, Subscribed Calendars → Calendriers abonnés, On My Mac → Sur mon Mac).

## Alert before a meeting

- [ ] **Position and look**: the card shows in the top-right corner, below the menu bar, slides in from the right, and follows the system appearance (light, dark); text stays readable over a light and a dark window.
- [ ] **Full-screen apps**: the alert shows above a Keynote and a PowerPoint presentation being played, and above a full-screen video (QuickTime, browser).
- [ ] **Multiple monitors**: with **All screens**, a card shows in the corner of every screen; with **Main screen only**, only the main one.
- [ ] **Typing is never interrupted**: while typing in another app when the alert appears, keystrokes (including ↩) keep going to that app.
- [ ] **Keyboard after a click**: click the card, then **↩** joins, **Esc** dismisses, **⌘S** snoozes (default delay), and the alert comes back after the delay.
- [ ] **First click**: the ×, **Snooze** and **Join** buttons react to the first click, without activating Soon first.
- [ ] **After the start**: **Now** during the first minute, then the header becomes **Started 1:00 ago** in orange and keeps counting.
- [ ] **Removal and snooze limit** (Settings › Alerts › Remove the alert): with 5 min, snoozing is no longer offered 5 minutes after the start and the alert is removed then; with 10 min, at 10 minutes; with **Never**, it stays until you answer, and snoozing is offered until the end of the meeting.
- [ ] **Same time**: two meetings starting at the same time show two cards, stacked, each with its **Join** button.
- [ ] **Stack**: leave an alert unanswered; the next meeting's alert shows below it on time. Dismiss the top one: the other moves up. `--test-alerts` (Debug) simulates a started meeting and two simultaneous ones.
- [ ] **End of the meeting**: with **Remove the alert** at 30 min or **Never**, the alert of a 25-minute meeting goes away at its end.
- [ ] **Test alert**: **Show a Test Alert** shows a card, then a second one 4 seconds later, below it.
- [ ] **Never twice**: a dismissed alert doesn't come back for that meeting.
- [ ] **Sleep and wake**: put the Mac to sleep before the alert time, wake it up less than 5 minutes after the start: the alert shows. More than 5 minutes after: it doesn't (with **Never**: it shows until the end of the meeting).
- [ ] **Screen sharing**: with **Hide the alert from screen sharing** on, share the whole screen in Teams, Zoom and Google Meet, and record it with QuickTime: note, for each, whether participants see the alert. Off: they see it.
- [ ] **VoiceOver**: the alert is announced when it appears, and VoiceOver reads the title, the time and the buttons.
- [ ] **Reduce motion** (Accessibility › Display): the alert appears without sliding or fading.
- [ ] **Reduce transparency**: the card becomes opaque and stays readable.
- [ ] **Increase contrast**: the card gets a visible border.
- [ ] **Sound**: the alert sound plays, or not with **Play the alert sound** off.

## Available slots

- [ ] **Menu**: **Available Slots** shows three slots within working days and hours, outside the lunch break and your events; clicking one copies it (**1 slot copied** under the icon) and **Copy All 3 Slots** copies the three, one per line with the full date.
- [ ] **Settings › Availability**: changing working days, hours, lunch break, length, free time around events, earliest start or spreading (one per half day, one per day) changes the slots at the next opening of the submenu.
- [ ] **All-day events**: a birthday or holiday doesn't block the day; an all-day event marked out of office does.
- [ ] **Nothing free**: with no working day checked, the submenu says **No available slot in the next two weeks**, and the shortcut beeps.
- [ ] **Shortcut**: a shortcut set for **Copy the next available slots** in Settings › Join copies them from any app.

## Updates

- [ ] **Homebrew**: with Soon installed by Homebrew and a newer version published, Settings › About shows `brew update && brew upgrade soon` on one line; the copy button copies it (a checkmark confirms), and pasting it in Terminal updates Soon.

## Focus

- [ ] With two shortcuts using **Set Focus** (on / off), chosen in Settings › Focus: Do Not Disturb turns on at the start of a meeting and off at the end.
- [ ] **Back to back**: two meetings 1 minute apart keep Focus on in between; 10 minutes apart, it turns off then on again.
- [ ] **Only with a video link** (default): a meeting without a link doesn't change Focus.
- [ ] **Error**: a deleted or renamed shortcut shows an error in Settings › Focus.

## Apple Intelligence

- [ ] **Turned off** (System Settings › Apple Intelligence & Siri): Settings › Intelligence explains why, the link and sentence options are hidden or disabled, everything else works.
- [ ] **Link fallback**: an event whose notes hold a link of an unknown service (`https://video.example.org/room/1234`): after a few seconds, the menu shows it with **✦**, and the link opens.
- [ ] **Natural-language summary**: the first line of the menu becomes a sentence of 90 characters at most, in the interface language.

## Daily summary

- [ ] The first line of the menu shows the number of meetings, the time in meetings (overlaps counted once), the longest run and the largest free slot within working hours; changing the working hours updates the free slot.

## Footprint

- [ ] **Idle**: in Activity Monitor, Soon stays at **0% CPU** between two minute ticks and under **50 MB** of memory. With Instruments (Time Profiler, Energy Log), no wake-up more often than once a minute outside alerts.

## Languages

- [ ] **French and English**: with the **Soon FR** and **Soon EN** schemes (or Settings › General › Interface language, then relaunch), every screen is translated: menu bar, menu, alert, settings, welcome tour, the macOS Calendar permission dialog. In French: `12 min`, `1 h 05`, `maint.`, `reste 18 min`, with non-breaking spaces.
