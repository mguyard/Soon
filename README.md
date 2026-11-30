<p align="center">
  <img src="Packaging/Icon/AppIcon.svg" width="160" alt="Soon icon" />
</p>

<h1 align="center">Soon</h1>

<p align="center">
  <strong>How long until your next meeting, in the menu bar.<br />
  And one keystroke to join it.</strong>
</p>

<p align="center">
  🇬🇧 <strong>English</strong> · 🇫🇷 <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <a href="https://github.com/mguyard/Soon/releases/latest"><img src="https://img.shields.io/github/v/release/mguyard/Soon?label=version&color=6D55F0" alt="Latest version" /></a>
  <a href="https://github.com/mguyard/Soon/releases/latest"><img src="https://img.shields.io/github/release-date/mguyard/Soon?label=released&color=6D55F0" alt="Latest release date" /></a>
  <a href="https://github.com/mguyard/Soon/releases"><img src="https://img.shields.io/github/downloads/mguyard/Soon/total?label=downloads&color=6D55F0" alt="Downloads" /></a>
</p>
<p align="center">
  <img src="https://img.shields.io/badge/macOS-27%2B-5A86FF?logo=apple&logoColor=white" alt="macOS 27 or later" />
  <img src="https://img.shields.io/badge/chip-Apple%20Silicon-5A86FF" alt="Mac with Apple silicon" />
  <img src="https://img.shields.io/github/languages/top/mguyard/Soon?color=F05138&logo=swift&logoColor=white" alt="Main language" />
  <img src="https://img.shields.io/badge/data-100%25%20on%20your%20Mac-A447D6" alt="Everything stays on your Mac" />
  <a href="LICENSE"><img src="https://img.shields.io/github/license/mguyard/Soon?color=A447D6" alt="GPL-3.0 license" /></a>
</p>
<p align="center">
  <a href="https://github.com/mguyard/Soon/issues?q=is%3Aissue+is%3Aopen+label%3Abug"><img src="https://img.shields.io/github/issues-search/mguyard/Soon?query=is%3Aissue%20is%3Aopen%20label%3Abug&label=open%20bugs&color=d73a4a" alt="Open bugs" /></a>
  <a href="https://github.com/mguyard/Soon/issues"><img src="https://img.shields.io/github/issues/mguyard/Soon?label=issues" alt="Open issues" /></a>
  <a href="https://github.com/mguyard/Soon/pulls"><img src="https://img.shields.io/github/issues-pr/mguyard/Soon?label=PRs" alt="Open pull requests" /></a>
  <a href="https://github.com/mguyard/Soon/commits/main"><img src="https://img.shields.io/github/last-commit/mguyard/Soon?label=last%20commit" alt="Last commit" /></a>
</p>

<p align="center">
  <a href="https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg">
    <img src="https://img.shields.io/badge/Download-Soon.dmg-6D55F0?style=for-the-badge&logo=apple&logoColor=white" alt="Download Soon.dmg" />
  </a>
  <br />
  <sub>Latest version · <a href="https://github.com/mguyard/Soon/releases">All versions and what's new</a></sub>
</p>

---

Soon lives in the menu bar. It shows how long until your next meeting (**12 min**), never its title, so it stays discreet when you share your screen. Press **⌃⌥J** and the meeting opens in Teams, Zoom or Meet. Just before it starts, an alert in the corner of the screen makes sure you don't miss it. And when someone asks when you're free, it copies your next available slots.

Soon reads the calendars already set up in the Calendar app (Exchange, iCloud, Google…). **Everything stays on your Mac**: no account, no server.

The interface is available in English and French.

## Contents

- [Installation](#installation)
- [Getting started](#getting-started)
- [Features](#features)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Settings](#settings)
- [Privacy](#privacy)
- [Troubleshooting](#troubleshooting)
- [Updating or uninstalling](#updating-or-uninstalling)
- [Contributing](#contributing)

## Installation

**Requirements:** a Mac with Apple silicon (M1 or later) running macOS 27 or later. Apple Intelligence is optional (System Settings › Apple Intelligence & Siri); without it, Soon finds meeting links with its own rules only.

1. [Download `Soon.dmg`](https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg), open it and drag **Soon** onto the **Applications** folder.
2. Open Soon. macOS blocks it the first time, because the app is not notarized by Apple:
   open **System Settings › Privacy & Security**, scroll down to the message about Soon and click **Open Anyway**. You only need to do this once.
3. The Soon icon appears in the menu bar, at the top of the screen. The app has no Dock icon.

**With [Homebrew](https://brew.sh):**

```bash
brew update                          # refreshes the tap if it is already on your Mac (Recto users)
brew tap mguyard/tap
brew trust --cask mguyard/tap/soon   # Homebrew asks you to trust casks from outside its official repository
brew install --cask soon
```

Step 2 still applies the first time you open it.

> [!NOTE]
> Soon is signed, but not notarized by Apple (notarization requires a paid membership). That is what triggers the warning the first time you open it.

## Getting started

When it first opens, Soon shows a welcome tour, one page per feature with its main settings and a preview:

1. **Welcome to Soon:** what it does, with a preview of the menu bar and the agenda.
2. **Calendar Access:** click **Allow Access to Calendar**, then confirm in the macOS dialog. Soon needs it to find your meetings; it never changes your events. Once allowed, uncheck the calendars to ignore (birthdays, holidays…).
3. **Menu Bar:** the **Display**, the time remaining during a meeting, and when the countdown shows.
4. **Join:** the shortcut to join the next meeting, and native apps.
5. **Alerts:** the alert before meetings, its delay, and hiding it from screen sharing, with a preview and **Show a Test Alert**.
6. **Availability:** working days and hours, lunch break and meeting length, with your next available slots.
7. **Focus and Intelligence:** Focus during meetings, links found by Apple Intelligence, the daily summary.
8. **Ready:** **Open at login** (off by default), the automatic update check, and a reminder of the shortcuts.

Settings changed there apply right away. You can show the tour again from **Settings › General › Welcome tour**.

Then look at the menu bar: the Soon icon (a small card) shows the time until your next meeting. Click it to see today's agenda.

## Features

### Menu bar

Four display modes, in **Settings › Menu Bar › Display**:

| Mode | Example |
|---|---|
| **Countdown only** (default) | `12 min` |
| **Countdown and title** | `12 min · Security steering c…` |
| **Icon only** | the icon alone |
| **Start time** | `14:30` (12- or 24-hour, as set in macOS) |

- **Discreet by default:** in the default mode, the meeting title never shows in the menu bar, so it stays out of screen sharing. Hover the icon to see it: `Next: Security steering committee at 14:30 (Teams)`, followed by the daily summary.
- **now** shows at start time, and for 5 minutes after a meeting has started. Minutes are always rounded up: with 30 seconds left, Soon shows `1 min`.
- **During a meeting, show the time remaining** (off by default): `18 min left`, with a small "play" icon, unless the next meeting starts within 5 minutes.
- **Show the countdown** only when the next meeting is close enough: 1 to 24 hours before (12 hours by default). Only today's meetings count: in the evening, tomorrow morning's meeting shows from midnight. Beyond that, or when there are no more meetings today, the icon shows an empty dot.
- In **Countdown and title** mode, the title is shortened to 10 to 40 characters (20 by default).
- Digits have a fixed width: the item doesn't move when the minutes change.

The icon is a small card with four variants: a title and an almost full bar (a meeting is coming), the title only (nothing left), a filled card (time remaining of the current meeting) and an exclamation mark (Calendar access is missing).

### Joining a meeting

A click on a meeting in the menu, the **Join** button of the alert or the keyboard shortcut opens the meeting:

- **In the app** when it is installed: Teams and Zoom (with the meeting password), and Webex. Turn it off with **Open in the native app when available** in **Settings › Join**.
- **Otherwise in your browser**, or in the browser chosen in **Open web meetings in**.
- **Without a link**, the event opens in Calendar.

Soon looks for the link in the event's URL, then its location, then its notes. It handles invitations from Outlook and Exchange, including HTML bodies and links hidden behind security redirections (Microsoft Safe Links, Proofpoint), even in invitations forwarded several times. Links to meeting options, help pages or downloads are ignored.

Recognized services: Microsoft Teams, Zoom, Google Meet, Webex, Slack huddles, FaceTime, GoTo Meeting, Whereby, Jitsi and Amazon Chime.

**Which meeting?** The next meeting if it starts within 5 minutes, otherwise the current one if it has a link, otherwise the next one. If there is nothing to join, Soon beeps and shows **No meeting to join** under its icon.

### Alert before a meeting

Just before a meeting (1 minute by default), an alert shows in the top-right corner of the screen, like a notification, above every app, even in full screen. It's a Liquid Glass card that follows your Mac's appearance (light or dark, reduced transparency, increased contrast). It shows the title, the time, the service, the number of attendees and a countdown in seconds; **Now** at start time, then, from one minute after the start, **Started 1:23 ago**, in orange. Unlike a notification, it stays until you answer, or until it is removed (5 minutes after the start by default).

The alert never takes the keyboard, so what you're typing is never interrupted: click it to use the keys below, or join with the global shortcut.

| Button | Key | Action |
|---|---|---|
| **Join** | ↩ | Joins the meeting and closes the alert. |
| **Snooze 2 min** | ⌘S | Shows the alert again later. The menu next to it offers 1, 2 or 5 minutes. Not beyond the removal of the alert. |
| **×** (top right) | Esc | Dismisses the alert, which won't come back for this meeting. |

- Each meeting has its own alert, even meetings that start at the same time. Alerts stack in the corner, like notifications: one left unanswered never delays the next one, and when one goes, the others move up.
- If the Mac was asleep at alert time, the alert shows when it wakes up, as long as the alert would still be shown (less than 5 minutes after the start by default).
- Without an answer, the alert is removed 5 minutes after the start, and always at the latest at the end of the meeting. In **Settings › Alerts › Remove the alert**: 1 to 30 minutes after the start, or **Never** (it stays until you answer; until the end of the meeting, it can still be snoozed and shows after the Mac wakes up).
- **Hide the alert from screen sharing** (on by default): you see it, people watching your screen don't. Some sharing apps capture the screen in a way that ignores this setting: check with yours before relying on it.
- In **Settings › Alerts**: the delay (at start time, or 1 to 10 minutes before), when to remove it, the default snooze, all screens or the main screen only, the alert sound, alerts only for meetings with a video link, and the calendars that get an alert. **Show a Test Alert** shows what it looks like: two alerts for fictitious meetings, a few seconds apart.

### Agenda menu

A click on the icon opens today's agenda:

- the **daily summary** on the first line: `6 meetings · 4 h 30 · 3 in a row 10:00–13:00 · free 15:00–16:00`;
- **In Progress**, then **Next**: each meeting with its calendar color, its time, its title and its service (`—` without a link);
- **Earlier Today** (submenu) and **Tomorrow** (submenu), which you can hide in **Settings › Menu Bar**;
- **Available Slots** (submenu): your next three free slots, see below;
- **Settings…** and **Quit Soon**.

Click a meeting to join it. Hold **⌥** to open it in Calendar instead. A **✦** next to the service means the link was found by Apple Intelligence.

### Available slots

When someone asks when you're free, open **Available Slots** in the menu: it shows your next three free slots over the next two weeks (1 hour by default). Click a slot to copy it, or **Copy All 3 Slots**. The copied text gives the full date, ready to paste in a message:

```
• Tuesday, December 1, 10:00–11:00
• Tuesday, December 1, 14:30–15:30
• Wednesday, December 2, 9:00–10:00
```

Slots follow your working days and hours and skip your lunch break. Events of the checked calendars take up time, except declined ones and those marked free; all-day events count only when marked out of office. Slots start on the hour or half hour.

In **Settings › Availability**: working days, working hours (9:00–18:00 by default, Monday to Friday), lunch break (12:00–13:30 by default), meeting length (15 minutes to 2 hours), free time kept around events, how soon a slot may start (1 hour from now by default) and how to spread them: one per half day (mornings end when the lunch break starts) or one per day. A keyboard shortcut can copy them too (none by default).

### Calendars and filters

In **Settings › Calendars**, check the calendars Soon uses, grouped by account. New calendars are used right away, unless you turn off **Enable new calendars automatically**.

| Events to hide | Default |
|---|---|
| All-day events | hidden |
| Declined events | hidden |
| Events I haven't answered | shown |
| Tentative events | shown |
| Events marked "Free" | hidden |
| Events without attendees (solo blocks, focus time) | shown |
| Events without a video link | shown |

**Titles to exclude:** words separated by commas (`Lunch, Focus, OOO`), regardless of case and accents.

Hidden events are ignored everywhere: menu bar, agenda, alerts, Focus, shortcut and daily summary.

Events lasting 24 hours or more, even with times (a conference, a trip), count as all-day events: they show under **All Day** on each day, with no countdown, alert or Focus. They still take up time for the available slots.

### Focus during meetings

macOS doesn't let apps switch Focus directly: Soon runs two shortcuts of yours instead, one at the start and one at the end of meetings.

1. In the Shortcuts app, create a shortcut with the **Set Focus** action: Do Not Disturb (or another Focus), turned on until turned off. Then a second one that turns it off.
2. In **Settings › Focus**, turn on **Run shortcuts at the start and end of meetings**, then choose each shortcut (**Refresh List** if they don't show up). **How to Create These Shortcuts** repeats these steps.

Between meetings that follow each other within 2 minutes, Focus stays on. Focus follows the meeting times, even if you dismiss the alert or don't join. By default, only meetings with a video link count. If a shortcut fails, the error shows in **Settings › Focus**.

### Apple Intelligence

When Soon finds no link with its own rules (a link lost in a long text, an unknown service), Apple Intelligence can look for it in the invitation, on your Mac. Turn it on or off with **Find meeting links when detection fails**, in **Settings › Intelligence**.

- **Safeguard:** a link the model proposes is kept only if it appears word for word in the invitation. Soon doesn't make anything up.
- Only meetings of the next 24 hours without a link are read, one at a time, in the background. The result is kept for 7 days: an unchanged event is never read twice.
- Without Apple Intelligence (Mac not eligible, turned off, model downloading), the setting explains why, and Soon works without it.

### Daily summary

**Show daily summary** (on by default) shows, at the top of the menu and in the icon's tooltip: the number of meetings, the time spent in meetings (overlapping meetings count once), the longest run of meetings (3 or more, or 2 hours or more, separated by 5 minutes at most) and the largest free slot left in your working hours (**Settings › Availability**).

With **Natural-language summary**, Apple Intelligence writes one sentence from these numbers only, never from the meetings' contents.

## Keyboard shortcuts

| Action | Default shortcut |
|---|---|
| Join the next meeting | **⌃⌥J** |
| Open the Soon menu | none |
| Copy the next available slots | none |

You can change or clear them in **Settings › Join**. They work from any app.

In the alert, once clicked: **↩** joins, **⌘S** snoozes, **Esc** dismisses.

## Settings

The settings window has a sidebar, one section per topic:

| Section | What you set there |
|---|---|
| **General** | Open at login, interface language (English or French), welcome tour, access to Calendar. |
| **Menu Bar** | Display, title length, icon, time remaining, when to show the countdown, past meetings and tomorrow in the menu. A preview shows the result. |
| **Calendars** | The calendars used, new calendars, events to hide, titles to exclude. |
| **Availability** | Working days and hours, lunch break, and the available slots (length, free time around events, earliest start). |
| **Join** | Native apps, browser for web meetings, keyboard shortcuts. |
| **Alerts** | The alert before meetings and its options, per calendar. |
| **Focus** | The shortcuts run at the start and end of meetings. |
| **Intelligence** | Apple Intelligence and the daily summary. |
| **About** | The installed version, new versions and the automatic update check. |

## Privacy

- **Everything stays on your Mac.** Soon reads your events with the Calendar access you grant, and never changes them. No account, no server, no analytics.
- **Network: one use, nothing else.** The update check reads the public list of Soon releases on GitHub, at launch and then at most once a day, when you open the menu or the settings. Nothing is sent except the request itself. Turn it off in **Settings › About**.
- **Apple Intelligence** runs on the Mac. It reads only the invitation's text (link search), or only the numbers of the day (natural-language summary).
- **Discreet:** with the default settings, meeting titles never show in the menu bar, and the alert is hidden from screen sharing.
- **Nothing in clear in the logs:** meeting titles, notes and links are never written in clear to the system log.
- **Lightweight:** when idle, Soon updates its countdown once a minute, and wakes up only for the next alert or Focus change.

## Troubleshooting

<details>
<summary><strong>No countdown in the menu bar</strong></summary>

- An exclamation mark on the icon: Soon doesn't have access to Calendar. Allow it in **System Settings › Privacy & Security › Calendars**, or from **Settings › General**.
- A card with no bar: no meeting is left today within the countdown window. Check **Show the countdown** in **Settings › Menu Bar** (12 hours before by default).
- The meeting is missing from the menu too: its calendar may be unchecked, or a filter hides it (declined, "Free", all-day…) in **Settings › Calendars**.
- **Icon only** mode shows no text: choose another **Display**.
</details>

<details>
<summary><strong>The meeting link is not found</strong></summary>

Check that the link is in the event's URL, location or notes in Calendar. Some services are not recognized yet: [open an issue](https://github.com/mguyard/Soon/issues/new/choose) with the invitation's text, **anonymized** (same structure, made-up names, links and meeting IDs). Meanwhile, Apple Intelligence can find it if it is available.
</details>

<details>
<summary><strong>Teams opens in the browser</strong></summary>

Check that **Open in the native app when available** is on in **Settings › Join** and that Microsoft Teams is installed. Only links of the `teams.microsoft.com/l/meetup-join/…` form open directly in the app; the others go through the browser, which then offers the app.
</details>

<details>
<summary><strong>The alert doesn't show above a presentation</strong></summary>

The alert shows above full-screen apps, in the top-right corner. Some presentation modes (Keynote, PowerPoint) lock the screen in a way that may hide it: try it with **Show a Test Alert** before an important presentation.
</details>

<details>
<summary><strong>The alert is visible in screen sharing</strong></summary>

Check **Hide the alert from screen sharing** in **Settings › Alerts**. Some sharing apps capture the screen in a way that ignores this setting; in that case, share a window rather than the whole screen.
</details>

<details>
<summary><strong>The Focus shortcut doesn't run</strong></summary>

Click **Refresh List** in **Settings › Focus**, then choose the shortcuts again (a renamed shortcut is no longer found). Run the shortcut once in the Shortcuts app to check that it works. The last error shows in **Settings › Focus**.
</details>

<details>
<summary><strong>macOS refuses to open Soon</strong></summary>

Open **System Settings › Privacy & Security**, scroll down to the message about Soon and click **Open Anyway**.
</details>

Something else? [Open an issue](https://github.com/mguyard/Soon/issues/new/choose).

## Updating or uninstalling

**Updating:** with Homebrew, run `brew update && brew upgrade`. Otherwise, download the [latest version](https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg), quit Soon (menu › **Quit Soon**) and replace the app in Applications. When a new version is out, the Soon menu says so: click that line to open **Settings › About**, which offers the download (or, if you installed with Homebrew, the `brew update && brew upgrade soon` command, with a button to copy it).

**Uninstalling:**

1. In Soon's settings, uncheck **Open at login**, then quit Soon.
2. With Homebrew, run `brew uninstall --cask soon`. Otherwise, move `Soon.app` to the Trash.
3. Remove Soon from **System Settings › Privacy & Security › Calendars**.
4. To also erase its settings and the links found by Apple Intelligence, run in Terminal:
   ```bash
   defaults delete com.mguyard.soon
   rm -rf ~/Library/Application\ Support/com.mguyard.soon
   ```

Your events stay in Calendar.

## Contributing

Bug reports and ideas are welcome, in English or French: [open an issue](https://github.com/mguyard/Soon/issues/new/choose). To build the app or propose a change, read the [contributing guide](CONTRIBUTING.md). Everyone taking part follows the [code of conduct](CODE_OF_CONDUCT.md).

## License

Soon is released under the [GNU GPL v3](LICENSE).
