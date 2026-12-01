# Changelog

All notable changes to Soon. Versions follow [semantic versioning](https://semver.org): a new feature raises the second number, fixes alone raise the last one. Each version lists its changes by kind, as in the release notes on GitHub:

- ✨ **New features** (`feat` commits)
- 🐞 **Bug fixes** (`fix` commits)
- 🔧 **Maintenance** (tooling, documentation)

## 1.1.4 — 2026-12-01

### 🐞 Bug fixes

- Teams: every Teams link opens in the app when it is installed, including the short `teams.microsoft.com/meet/…` links that replace `…/l/meetup-join/…` ones, and `teams.cloud.microsoft`, `teams.live.com` and government cloud links. They used to open in the browser. An app left in the Trash is ignored: the link then opens in the browser.

## 1.1.3 — 2026-11-30

### 🐞 Bug fixes

- Menu: **Soon X is available…** opens Settings › About, where the new version is, instead of Settings › General.

## 1.1.2 — 2026-11-30

### 🐞 Bug fixes

- Welcome tour: the edges of the glass demo panel no longer show the windows around Soon. The blocks on the panel used a system material, which can draw what lies behind the window; they now use Liquid Glass, as in Recto.

## 1.1.1 — 2026-11-30

### 🐞 Bug fixes

- Memory: Settings and the welcome tour used about 90 MB of graphics memory for their background, kept after closing them. The background is now drawn without Metal: about 30 MB with a window open, instead of 120 MB.
- Settings › General: the welcome tour is no longer described as three pages.

## 1.1.0 — 2026-11-30

### ✨ New features

- Alert: **Now** during the first minute after the start, then the header shows **Started 1:00 ago** in orange, counting.
- Settings › Alerts › Remove the alert: 1 to 30 minutes after the start (5 by default), or never. The same delay limits snoozing and the catch-up after sleep.
- Alerts stack like notifications, one card per meeting, even for simultaneous meetings: an unanswered alert no longer delays the next one. An alert is always removed at the latest at the end of its meeting.
- Show a Test Alert shows two alerts, a few seconds apart.
- Settings › Calendars › Titles to exclude: a list with + and − instead of a single comma-separated field.

### 🐞 Bug fixes

- Calendars: real accounts first, alphabetically, then On My Mac, Subscribed Calendars and Other.

## 1.0.4 — 2026-11-30

### 🐞 Bug fixes

- Agenda menu: hovering a meeting shows its calendar and account instead of repeating the title (the full title only when it is truncated).
- Calendars are sorted alphabetically, accounts first, and the generic account names are translated (Other, Subscribed Calendars, On My Mac).

## 1.0.3 — 2026-11-30

### 🐞 Bug fixes

- Alert: the Join button stays blue (active) even when Soon isn't the frontmost app, which is almost always the case when the alert appears.
- Welcome tour: the demo pointer fades out once a demo has played.

## 1.0.2 — 2026-11-30

### 🐞 Bug fixes

- Settings › About: when installed with Homebrew, the update card shows `brew update && brew upgrade soon` (without `brew update`, Homebrew doesn't see the new version), with a button to copy it.

## 1.0.1 — 2026-11-30

### 🐞 Bug fixes

- Events lasting 24 hours or more, even with times, count as all-day events: no more "in progress" meeting for three days during a conference.

### 🔧 Maintenance

- Offscreen diagnostics list the events hidden by the filters, with the reason.

## 1.0.0 — 2026-11-30

First version.

### ✨ New features

- **Menu bar** (M1): time until the next meeting, with four display modes (countdown only by default, countdown and title, icon only, start time), optional time remaining during a meeting, lookahead window limited to today's meetings, tooltip with the next meeting and the daily summary. Monospaced digits, one refresh per minute.
- **Calendars and filters** (M1): calendars grouped by account, new calendars enabled automatically, filters for all-day, declined, unanswered, tentative, "Free" events, events without attendees or without a video link, and title keywords.
- **Joining** (M2): link detection in the event URL, location and notes (Teams, Zoom, Google Meet, Webex, Slack, FaceTime, GoTo Meeting, Whereby, Jitsi, Amazon Chime), Safe Links / Proofpoint / Google redirects unwrapped, native apps for Teams, Zoom and Webex, choice of browser. Tested on a corpus of 34 fictitious invitations.
- **Agenda menu** (M2): daily summary, in progress, next, earlier today, tomorrow; ⌥-click opens the event in Calendar.
- **Keyboard shortcuts** (M2): join the next meeting (⌃⌥J), open the menu (none by default).
- **Alert** (M3): before each meeting, a notification-style Liquid Glass card in the top-right corner that follows the system appearance, above full-screen apps, on every screen or the main one; it never takes the keyboard and stays until answered (or 5 min after the start). Join, Snooze (1, 2 or 5 min, capped at start + 5 min), Dismiss, with ↩, ⌘S and Esc once clicked; catch-up after sleep; hidden from screen sharing by default.
- **Available slots**: the next three free slots over two weeks, from the menu or a shortcut, copied with their full date; working days and hours, lunch break, meeting length (1 h by default), free time around events, earliest start and spreading (one per half day or per day) in Settings › Availability.
- **Focus** (M4): two shortcuts of your choice at the start and end of meetings, kept on across back-to-back meetings.
- **Apple Intelligence** (M5): meeting link found by the on-device model when detection fails, kept only if it appears word for word in the invitation; optional one-sentence daily summary.
- **Polish** (M6): English and French, VoiceOver labels and announcements, Reduce motion, Reduce transparency and Increase contrast in the alert, Liquid Glass icon, welcome tour, update check, signed .dmg.
