# Icon

The app icon comes in two versions:

- **`Packaging/AppIcon.icon`**: the Liquid Glass version, with the highlights and the dark, tinted and clear variants of macOS. Xcode and `build-app.sh` compile it with `actool` (shipped with Xcode) and embed it in the app in `Assets.car`.
- **`Packaging/AppIcon.icns`**: the classic version, always included as a fallback.

`Packaging/Icon/AppIcon.svg` (light) and `Packaging/Icon/AppIcon-dark.svg` (dark) are the flat versions; the light one is the image shown at the top of the README. `Packaging/Icon/AppIcon-1024.png` and `AppIcon-dark-1024.png` are their renderings at 1024 px.

The drawing ("Everyone's here"): the card of your next meeting, tilted by -6°, at the moment the attendees are there and the progress bar is almost full: it starts soon. Off-white card (`#F6F3FF`), title and subtitle bars, three attendees (`#5AA8FF`, `#FF8AC2`, `#4CD97B`) and an orange progress bar (`#F2711C`), with translucent lines in the background, on a blue to violet gradient. Only colors from the Recto palette. No text, no digits.

## Edit the Liquid Glass icon

Open `Packaging/AppIcon.icon` in Icon Composer, shipped with Xcode (Xcode › Open Developer Tool). Save, then rebuild the app. To keep the change, report it in `Scripts/make_icon.py`, which rebuilds the package from the layers.

## Layers

The layers are in `Packaging/Icon/Layers/`. Each SVG is 1024 × 1024, transparent, and already places its drawing in the right spot (within the central 80%): import them into Icon Composer without moving them.

| Group (top to bottom) | Layers | Settings |
|---|---|---|
| Progress | `04-progress.svg` (glass) | The highlighted element: individual lighting, chromatic shadow, highlights, 15% translucency |
| Card | `03-content.svg`, `02-card.svg` (glass) | combined lighting, neutral shadow, 5% translucency so the card stays white |
| Lines | `01-lines.svg` | No effect; the 22% opacity is in the SVG |

Background, diagonal from the top left to the bottom right:

- **Light**: `#5B8CFF` to `#8B5CF6`.
- **Dark**: `#1E2C66` to `#3B1F6E`.

After changing a layer or the flat version, rebuild `AppIcon.icon`, `AppIcon-1024.png` and `AppIcon.icns`:

```bash
python3 Scripts/make_icon.py
```

## Menu bar icon

The menu bar icon is drawn in code, as a template image that macOS tints for light, dark and tinted menu bars, in `Sources/Soon/UI/MenuBarGlyph.swift`. Its sources, 18 × 18 pt, black on transparent, are in `Packaging/Icon/MenuBar/`: change the SVG and the code together. Same concept as the app icon ("mini card": the card reduced to a title line and the progress bar), in four variants:

| Variant | File | When |
|---|---|---|
| Card outline, title and almost full bar | `soon-upcoming.svg` | A meeting is coming. |
| Card outline, title only | `soon-none.svg` | No more meetings, or none within the countdown window. |
| Filled card, title and bar cut out | `soon-live.svg` | Time remaining of the current meeting. |
| Card outline with an exclamation mark | `soon-no-access.svg` | Calendar access is missing. |

The Debug build (Soon Dev) adds a small hammer to it.
