# Contributing to Soon

Thanks for your interest in Soon! This guide explains how to report a problem, build the app and propose a change. By taking part, you agree to the [code of conduct](CODE_OF_CONDUCT.md).

You may write issues and pull requests in English or French.

## Report a bug or suggest an idea

Use [GitHub issues](https://github.com/mguyard/Soon/issues/new/choose): a form guides you for bugs and feature requests. First search the [existing issues](https://github.com/mguyard/Soon/issues?q=is%3Aissue) to avoid duplicates.

> [!IMPORTANT]
> When you attach an invitation (a meeting link Soon doesn't find, for example), **replace the real data**: meeting titles, names, e-mails, meeting links, IDs and passwords. Keep the structure (line breaks, HTML, Safe Links wrapping): that is what matters. An issue is public.

## Set up your Mac

- Mac with Apple silicon, macOS 27 or later.
- **Xcode 27** or later, from the App Store, then:
  ```bash
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
  ```
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen)**, which generates the Xcode project:
  ```bash
  brew install xcodegen
  ```

Then:

```bash
git clone https://github.com/mguyard/Soon.git
cd Soon
xcodegen                   # creates Soon.xcodeproj from project.yml
git config core.hooksPath .githooks   # runs Scripts/check.sh before each push
open Soon.xcodeproj
```

`Soon.xcodeproj` is not tracked by git: you can regenerate it at any time with `xcodegen`. **Never edit it by hand**: change `project.yml`, then run `xcodegen` again. Swift files added to `Sources/Soon` are picked up automatically.

## Signing: keep Calendar access across builds

By default, the app is signed locally (ad hoc). It runs without a developer account, but macOS asks for Calendar access again after every build. To avoid this, sign with a stable certificate.

**Option 1: Apple Development certificate** (free, with an Apple account). Xcode › Settings › Accounts, add your account, then "Manage Certificates" › "+" › Apple Development.

**Option 2: "Soon Code Signing" self-signed certificate** (no Apple account needed). You create it once, in the login keychain, valid for 10 years:

```bash
./Scripts/create-signing-cert.sh    # macOS asks for your password to trust it
```

Then declare the certificate in `Packaging/Local.xcconfig` (ignored by git), and run `xcodegen` again:

```
CODE_SIGN_STYLE = Manual
CODE_SIGN_IDENTITY = Soon Code Signing
DEVELOPMENT_TEAM =
```

With an Apple Development certificate, set `Apple Development` as the identity and add your Team ID. `Scripts/build-app.sh` detects the available certificate on its own, in this order: `SOON_SIGN_IDENTITY`, Developer ID, Apple Development, Soon Code Signing.

> [!CAUTION]
> The certificate's private key **never** goes into git: any app signed with it would inherit the permissions granted to Soon.

## Run the app from Xcode

**⌘R** builds the app and runs it under the debugger. Breakpoints, the console and Instruments work as for any other app.

- **"Soon" scheme**: the interface follows the system language.
- **"Soon EN" scheme**: the interface is forced to English.
- **"Soon FR" scheme**: the interface is forced to French.

Good to know:

- **Soon Dev, alongside the installed version.** The Debug build is called **Soon Dev** (`com.mguyard.soon.debug`) and can run at the same time as Soon installed from the .dmg:
  - its own app file, `Soon Dev.app` (executable `Soon Dev`), so System Settings never mixes it up with the installed `Soon.app`: granting a permission to one doesn't remove it from the other;
  - its own settings and Calendar permission (it appears as "Soon Dev" in System Settings). If a permission list needs the app itself, drag `Soon Dev.app` into it (Xcode › Product › Show Build Folder in Finder › Products/Debug);
  - its own default shortcut, with an extra ⇧: **⌃⌥⇧J** (a global shortcut belongs to one app only);
  - a small hammer on its menu bar icon.

  The name comes from the `SOON_DISPLAY_NAME` and `PRODUCT_NAME` build settings of the Debug configuration (`project.yml`); the Swift module stays `Soon` (`PRODUCT_MODULE_NAME`). Production builds (Release, `build-app.sh`) stay "Soon" and `Soon.app`.
- **No Dock icon.** It is a menu bar app: its icon is at the top of the screen. Xcode's Stop button quits it.
- **Opening `Package.swift`** in Xcode allows a simple build check, but the resulting binary is not a real app (no Info.plist, no translations, no icon): Calendar access does not work.

From the command line:

```bash
xcodebuild -project Soon.xcodeproj -scheme Soon -configuration Debug build
```

### Screenshots without a screen

The Debug build can render its windows offscreen, for example when the screen is locked. Launch it through `open` rather than by running the binary:

```bash
open -W -n "<path to>/Soon Dev.app" --args --snapshots /tmp/soon-shots
```

The app writes PNG files, in light and dark mode, then quits: every settings section, the eight pages of the welcome tour, the alert (one and two meetings) and the four menu bar icons. It also writes `agenda.txt`, the structure of the agenda menu built from your real events, **with titles masked** (only their length), and the domains of the links found in meetings without a detected link.

Tinted glass (`.glassEffect(.regular.tint(…))`) doesn't render offscreen: these screenshots check the layout and the texts, not the exact look.

**Permissions and the terminal.** When an app is launched from a terminal (even through `open`), macOS may attribute its permissions to the terminal app: Soon Dev then reads Calendar with the terminal's access and doesn't appear in System Settings › Privacy & Security › Calendars. To test permissions as a user would get them (first request, refusal, "Soon Dev" in the list), launch Soon Dev from Xcode or the Finder.

Offscreen, the welcome tour demos show their final state. To watch them run, open the tour directly on a page (Debug build only): `open -n "<path to>/Soon Dev.app" --args --onboarding 6`. `--test-alert` shows the test alert at launch, `--test-alerts` a stack of three (a started meeting and two simultaneous ones). `--no-dev-badge` removes the hammer from the menu bar icon, for screenshots. `--retina-screen` opens the welcome tour on a Retina display, for sharp screenshots. `--settings calendars` opens Settings on a section (`general`, `menuBar`, `calendars`, `availability`, `join`, `alerts`, `focus`, `intelligence`, `about`).

`--test-alert` shows a test alert right after launch, to check the window, its level and screen sharing.

## Tests

The tests cover the logic of `Sources/Soon/Core`: link detection and unwrapping, native links, filters, the scheduler (current, next and joinable meeting, midnight, daylight saving time), the menu bar display, the countdown in English and French, alerts (catch-up after sleep, snooze limits), Focus runs, the daily summary and the AI safeguard. They use [Swift Testing](https://developer.apple.com/documentation/testing) and run with SwiftPM, without launching the app or touching your calendars:

```bash
swift test
```

They are in `Tests/SoonTests/`. A bug fix in the logic comes with a test that reproduces the bug. The French translations are read directly from `Packaging/Localization/fr.lproj`.

**Invitation corpus.** `Tests/SoonTests/Fixtures/Invitations/` holds one fictitious invitation body per file (`.txt` or `.html`): Teams with Safe Links, several links, forwarded twice, Zoom with password, vanity URLs, Meet, Webex, Proofpoint, French and English bodies, and cases with no link at all. `InvitationCorpusTests.swift` lists the expected link for each one (and checks that every file is listed). To add one, drop the file, then add its line to the table. An invitation whose link Soon misses is the best bug report: add it to this folder.

**Examples are always fictitious**: made-up titles, names, domains (`example.com`), meeting IDs and passwords.

## Check before pushing

```bash
./Scripts/check.sh              # tests, translations, READMEs, Release build (about two minutes)
./Scripts/check.sh --no-build   # without the Xcode build
```

The script runs `swift test`, `check-l10n.py`, checks that `README.md` and `README.fr.md` have the same sections, then builds in Release (in a temporary folder, deleted afterwards) and fails on any warning in Soon's code. With `git config core.hooksPath .githooks`, it runs automatically before each `git push`; `git push --no-verify` skips it when really needed. There is no CI build: this script is the check.

## Build and install the full app

```bash
./Scripts/build-app.sh --install
```

The script builds in Release (optimized, dead code stripped), assembles `Soon.app` (Info.plist, translations, icons), signs it with the hardened runtime, **moves** it to `~/Applications`, then launches it.

| Command | Result |
|---|---|
| `./Scripts/build-app.sh` | `dist/Soon.app` |
| `./Scripts/build-app.sh --install` | installs to `~/Applications` and launches the app |
| `./Scripts/build-app.sh --dmg` | `dist/Soon-<version>.dmg` |

Optional variables, never committed: `SOON_SIGN_IDENTITY` (the certificate to use) and `SOON_NOTARY_PROFILE` (a `notarytool` keychain profile, to notarize the .dmg with a Developer ID certificate). The build number is the number of git commits.

Publishing releases is described in [docs/RELEASING.md](docs/RELEASING.md).

## Code layout

```
Sources/Soon/
  App/           launch, central controller (AppController), settings (Preferences), translations, logs, update check
  Core/          pure, tested logic: Meeting, link detection and unwrapping, native links, filters,
                 scheduler, menu bar display, countdown, daily summary, available slots, alerts, Focus runs, AI safeguard
  Calendar/      EventKit access; each event becomes a Meeting right away
  Intelligence/  Apple Intelligence: link fallback and its queue and cache, daily summary sentence
  Automation/    global shortcuts (Carbon), opening meetings, Focus shortcuts (shortcuts tool)
  UI/            menu bar item and icon, agenda menu with available slots, notification-style alert, style (from Recto), offscreen screenshots
    Settings/    settings window: sidebar and sections
    Onboarding/  welcome tour, one page per feature
Tests/SoonTests/ logic tests (swift test), invitation corpus in Fixtures/Invitations/
Packaging/       Info.plist, entitlements, signing (.xcconfig), icons, translations
Scripts/         check.sh, build-app.sh, release.sh, create-signing-cert.sh, check-l10n.py, make_icon.py, make_dmg_background.swift
.githooks/       pre-push (runs Scripts/check.sh)
docs/            release publishing, icon
project.yml      Xcode project description (XcodeGen)
Package.swift    Swift package, used by build-app.sh and swift test
```

The app version is set in a single place: `MARKETING_VERSION` in `project.yml`, with three numbers (`1.0.0`).

## Project rules

A change must respect these principles, which define Soon:

- **Swift 6, strict concurrency, no warnings.** `check.sh` fails on any warning in Soon's code.
- **Frugality.** The app runs all day. While idle, only two timers exist: one aligned on the next minute (the countdown) and a one-shot timer for the next alert or Focus change. Never a timer every second outside the alert window. The agenda menu is built only when it opens.
- **Discreet by default.** With the default settings, a meeting title never shows in the menu bar text.
- **The AI makes nothing up.** A link proposed by the model is kept only if it appears word for word in the invitation (`LinkGrounding`). The daily summary sentence is written from the numbers only.
- **Everything stays on the Mac.** No data is sent anywhere. The only network access is the update check (`UpdateChecker`), which can be turned off. Never add another one (no telemetry).
- **Logs.** Never write meeting titles, notes or links to the log in clear (`os.Logger` with `.private` interpolation).
- **Pure logic in `Core/`.** No AppKit, no EventKit: it takes values and an explicit `now`, and is tested.
- **Code comments in French.**

### Translations

All interface strings go through `L10n.t("English text")` or `L10n.f(...)`: the key is the English text. The countdown and the daily summary go through `CountdownFormatter.localize(...)` and `format(...)`, with the same table. After any addition, translate it in `Packaging/Localization/fr.lproj/Localizable.strings`, then check:

```bash
python3 Scripts/check-l10n.py --fix-en    # must report 0 problems
```

To add a language, copy `fr.lproj` (for example to `de.lproj`), translate the values, then add the language code to `CFBundleLocalizations` in `Packaging/Info.plist`.

### Icon

See [docs/ICON.md](docs/ICON.md). The icon is generated by `python3 Scripts/make_icon.py`.

## Propose a change

1. Fork the repository and create a branch from `main` (`feat/bluejeans-links`, `fix/webex-personal-room`…).
2. Before opening the pull request, check that:
   - `./Scripts/check.sh` passes (build without warnings, tests, translations, READMEs);
   - you have tested the changed case in the app (Debug build or `build-app.sh --install`), and the items of [TESTING.md](TESTING.md) it touches.
3. For a change visible to users, add a line to `CHANGELOG.md` under `## Unreleased`, in the section of its kind (✨ New features, 🐞 Bug fixes, 🔧 Maintenance).
4. Open a pull request against `main` and fill in the template.

Every change, the maintainer's included, goes through a pull request: nothing is pushed directly to `main`. The release notes are the list of merged pull requests, sorted by the label set from their title.

**Commit messages and PR titles** are in English, in [Conventional Commits](https://www.conventionalcommits.org/en/) format:

```
<type>: <description>
```

Types: `feat` (feature), `fix` (bug fix), `docs`, `refactor`, `perf`, `test`, `chore`, `ci`.

The PR title is checked automatically, and its type sets the label that sorts the change in the notes of the next release.
