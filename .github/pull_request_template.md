## Description

<!-- What this pull request changes, and why. -->

Related issue: <!-- "Closes #123" closes the issue on merge -->

## Type of change

- [ ] 🐞 Bug fix (`fix`)
- [ ] ✨ New feature (`feat`)
- [ ] ♻️ Refactoring, no visible change (`refactor`)
- [ ] ⚡ Performance (`perf`)
- [ ] 📝 Documentation (`docs`)
- [ ] 🔧 Tooling, scripts, CI (`chore` / `ci`)

<!-- The PR title follows Conventional Commits: "fix: Webex personal room links not detected". -->

## How to test

<!-- The steps to check the change in the app. For link detection: an invitation text, with fictitious data. -->

1.
2.

## Screenshots

<!-- For any interface change: before / after, in French and in English if strings change. -->

## Checks

- [ ] `./Scripts/check.sh` passes (tests, translations, READMEs, build without warnings under Swift 6).
- [ ] I tested the change in the app (Debug build or `./Scripts/build-app.sh --install`).
- [ ] New strings go through `L10n`, are translated, and `python3 Scripts/check-l10n.py --fix-en` reports 0 problems.
- [ ] No timer faster than once a minute while idle, no data leaves the Mac, and links suggested by the AI are still checked against the invitation text.
- [ ] The documentation is up to date (README for users, CONTRIBUTING.md for development).
- [ ] No real personal data in the code, tests, screenshots or examples.
