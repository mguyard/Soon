# Publishing a release

Maintainer only. A release is a [GitHub Release](https://github.com/mguyard/Soon/releases) with the `Soon.dmg` file attached.

## Before the first release

The Homebrew cask doesn't exist yet: create `Casks/soon.rb` once by hand in [mguyard/homebrew-tap](https://github.com/mguyard/homebrew-tap), on the model of `Casks/recto.rb` (download URL `https://github.com/mguyard/Soon/releases/download/v#{version}/Soon.dmg`, `app "Soon.app"`, a `depends_on macos:` line for macOS 27 or later, and a `zap` stanza with `~/Library/Preferences/com.mguyard.soon.plist` and `~/Library/Application Support/com.mguyard.soon`). `release.sh` then updates its `version` and `sha256` lines. Until it exists, `release.sh` publishes the Release and prints the version and checksum to put in the cask.

Also create the **"Soon Code Signing"** certificate once (see [Signing](#signing)).

## Steps

1. Open a pull request `chore: bump version to X.Y.Z` that bumps `MARKETING_VERSION` in `project.yml`, with three numbers (for example `"1.2.0"`), and turns `## Unreleased` in `CHANGELOG.md` into `## X.Y.Z — YYYY-MM-DD`. Once `./Scripts/check.sh` passes, merge it, then update your local `main` (`git switch main && git pull`). Like every change, the bump goes through a pull request, never a direct push to `main`.

   Installed copies find the new version through the GitHub API (latest published Release, drafts and pre-releases ignored), at most once a day, and announce it in the menu and in Settings › About.
2. Run:

   ```bash
   ./Scripts/release.sh            # or --draft to review the Release before publishing it
   ```

The script:

1. checks that `main` is clean and up to date with GitHub, that the version does not exist yet and that a signing certificate is available;
2. builds the .dmg with `build-app.sh --dmg`;
3. creates the `v<version>` tag and publishes the Release with:
   - the .dmg, under the stable name **`Soon.dmg`**, so that the README link
     `https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg` always points to the latest version;
   - notes: installation instructions (in English, with a folded French version), SHA-256 checksum of the .dmg, and the pull requests merged since the previous version, listed by GitHub.
     Changes are sorted (New features, Bug fixes…) according to the label of each pull request
     (`.github/release.yml`), set from its title. This is why every change goes through a pull request: a commit pushed directly to `main` would not appear. `CHANGELOG.md` is not copied into the notes, which would repeat the same changes;
4. updates the Homebrew cask (`Casks/soon.rb` in [mguyard/homebrew-tap](https://github.com/mguyard/homebrew-tap)) with the new version and checksum, so that `brew update && brew upgrade` offers it (Homebrew reads its local copy of the tap: `brew update` refreshes it). With `--draft`, this step is skipped, since the .dmg is not public yet: once the draft is published, update `version` and `sha256` in the cask by hand (the script prints both).

You need [GitHub CLI](https://cli.github.com) signed in (`gh auth login`).

The build number (`CFBundleVersion`) is the number of commits on the branch: it increases on its own.

## The .dmg

`./Scripts/build-app.sh --dmg` produces `dist/Soon-<version>.dmg`. When opened, the window shows `Soon.app` next to a shortcut to Applications, on a background with arrows from one to the other and the first-launch help ("Open Anyway"), in English and French: you install by dragging the app onto Applications. Once the .dmg is created, `dist/Soon.app` is deleted.

How it is built (`diskutil image`, since `hdiutil` is deprecated):

1. A staging folder gets `Soon.app`, a link to `/Applications` and `.background/background.tiff` (copied from `Packaging/dmg-background.tiff`).
2. `diskutil image create from --format RAW` makes a writable image, then `diskutil image attach` mounts it on `/Volumes/Soon`. The script stops if a volume named "Soon" is already mounted: eject it first.
3. The script drives the Finder (`osascript`) to lay out the window: 660 × 420, icon view, icons of 128 at (180, 190) and (480, 190), background picture. **The first time, macOS asks to allow your terminal to control the Finder** (System Settings › Privacy & Security › Automation): allow it, or the layout fails.
4. The volume is ejected, then `diskutil image create from --format ULFO` writes the final compressed, read-only .dmg.

The background comes from `Scripts/make_dmg_background.swift` (`swift Scripts/make_dmg_background.swift`), which renders `Packaging/dmg-background.tiff` at 1x and 2x. Its positions must match the ones in `build-app.sh`.

## Signing

Published releases (the app inside the .dmg) are signed with the self-signed **"Soon Code Signing"** certificate, created by `./Scripts/create-signing-cert.sh` (see [CONTRIBUTING.md](../CONTRIBUTING.md#signing-keep-calendar-access-across-builds)), with the hardened runtime. They are not notarized: on first launch, macOS blocks the app, and the user must click "Open Anyway" in System Settings › Privacy & Security. The notes of each Release explain this.

**The .dmg itself is not signed** with this certificate, only with a Developer ID. A downloaded .dmg signed with a self-signed certificate is refused as soon as it is opened ("Apple could not verify…", with no "Open Anyway"); unsigned, it opens normally, and only the app asks for "Open Anyway" on first launch. To check a .dmg as a user would get it: copy it, add the quarantine attribute (`xattr -w com.apple.quarantine "0081;6b0d4c43;Safari;00000000-0000-0000-0000-000000000000" copy.dmg`), then `open copy.dmg`: it must mount without any dialog.

To use another certificate, set `SOON_SIGN_IDENTITY` (never committed).

**Always sign with the same certificate.** macOS ties the Calendar permission to the signing identity: a new certificate forces every user to grant it again.

- **Backup**: Keychain Access › "My Certificates" › right-click "Soon Code Signing" › Export, in `.p12` format with a strong password. Store this file in a password manager.
- **On another Mac**: double-click the `.p12`, then in Keychain Access, double-click the certificate › Trust › Code Signing: "Always Trust".
- **Lost?** Create a new one with `./Scripts/create-signing-cert.sh`. Everyone will have to allow Calendar access again, once.

## Notarization (optional, paid)

With a **Developer ID** certificate (Apple Developer Program, €99/year), the app opens without a warning on any Mac. `build-app.sh` can notarize: store your credentials in the keychain once,

```bash
xcrun notarytool store-credentials soon --apple-id you@example.com --team-id ABCDE12345
```

then run `SOON_NOTARY_PROFILE=soon ./Scripts/build-app.sh --dmg`. The script signs with the Developer ID certificate, sends the .dmg to Apple, waits for approval and staples the notarization ticket to it. You would then need to adapt `release.sh` and the Release notes, which assume a non-notarized app.
