# Security policy

Soon reads your calendars on your Mac: meeting titles, times, attendees count, locations and invitation texts. It can also open meeting links and run two shortcuts of your choice. Security reports are taken seriously.

## Supported versions

Only the [latest release](https://github.com/mguyard/Soon/releases/latest) receives security fixes. Please check that the problem still exists in it before reporting.

## Reporting a vulnerability

**Please do not open a public issue.** Report it privately through GitHub instead:

1. Go to the [Security tab](https://github.com/mguyard/Soon/security) of the repository.
2. Click **Report a vulnerability**.
3. Describe the problem, how to reproduce it, and its possible impact. You can write in English or French.

Only you and the maintainer can see the report. You will get a first answer within a week. Once a fix is released, the advisory is published, with credit to you if you wish.

## What is in scope

For example:

- a crafted invitation that makes Soon open something other than a meeting link, run code, or run a shortcut the user didn't choose;
- calendar data leaving the Mac, beyond the optional update check described in the [README](README.md#privacy);
- meeting titles, notes or links written to the system log in clear text;
- a weakness in how releases are built or signed (`Scripts/build-app.sh`, `Scripts/release.sh`).

A bug without security impact (a link not found, a wrong countdown) is better reported as a [regular issue](https://github.com/mguyard/Soon/issues/new/choose).
