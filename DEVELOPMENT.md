# Contrasterific: development notes

The [README](README.md) is the product page. This file covers how the app works and how to build it.

Contrasterific is a Mac menu bar app that checks color contrast against WCAG 2.x. Pick or paste two colors and the bar paints itself in your pair, with the ratio and verdict right there. Expand it for AA and AAA results by text size, a live type preview and recent pairs. Copy any hex in one click.

It lives in the menu bar: there is no Dock icon and no main window. Click the split circle. The popover is the whole app, in two views: a simple bar, and the same bar with a details panel below it.

Jacob McDaniel owns it. It requires macOS 13 or later. The interface is SwiftUI. The contrast math is a separate Swift package, ContrastCore, with unit tests that run on macOS and on Linux.

The sample pair is electric yellow `#FFD60A` on deep violet `#3A0CA3`. The ratio is **8.44:1**, badge **AAA**. Settings, Reset sample colors, brings it back.

The earlier sample, `#FC414A` on `#2D2D31`, is still the worked example in the tests: **3.91:1**, badge **AA Large**, headline "Passes AA from 18 pt, or 14 pt bold. Fails AAA."

## Run it on your Mac

1. Install Xcode 15 or later.
2. Open `Contrasterific.xcodeproj`.
3. Select the Contrasterific scheme.
4. Signing is manual and ad hoc (`CODE_SIGN_IDENTITY` is `-`), which is Sign to Run Locally. If Xcode asks for a team, keep Sign to Run Locally, or choose your Personal Team.
5. Press Run.
6. The running app is the menu bar icon.

Right-click the icon (Control-click works too) for Open Contrasterific, Copy Foreground Hex, Copy Background Hex, Copy Both Colors, Launch at Login, Settings, and Quit Contrasterific.

A Release `.app` from Terminal:

```bash
./scripts/package-app.sh
```

The script needs `xcodebuild`. The app lands under `build/DerivedData/Build/Products/Release/Contrasterific.app`.

Run it from the Xcode project. ContrastCore has no app target. A bare package executable would show a Dock icon and could not register as a login item.

## Copying hex

Each color has a copy icon in its field on the bar, next to the eyedropper. One click puts that color on the clipboard. The button switches to a checkmark and the word Copied for 1.4 seconds.

**Copy both colors** sits under Recent in the details panel. The default clipboard text is:

```
Foreground #FC414A
Background #2D2D31
```

The same three copies are on the menu bar menu. If the popover is closed, the icon flashes a checkmark.

Copy uses the committed color, the same value the ratio and the swatch use. An unfinished edit does not replace it.

Settings, under Clipboard, chooses the format:

| Include # | Uppercase | Example |
| --- | --- | --- |
| on | on | `#2D2D31` |
| off | on | `2D2D31` |
| on | off | `#2d2d31` |
| off | off | `2d2d31` |

The default is `#` and uppercase. The hex fields show that same format when you are not editing them. A color whose alpha is not 255 copies eight digits, for example `#FC414A80`.

## Using the popover

**The bar.** Collapsed, the popover is exactly as wide as the bar. The ratio sits 16 points after the Background field. The bar is painted with the pair you are checking: the bar is the background color and the ratio is drawn in the foreground color, so the ratio itself is the preview. The verdict badge, the two color fields and the buttons sit on solid wells, so they stay readable even when the pair fails. Left to right: verdict, Foreground, swap, Background, ratio, details chevron, settings.

**Details.** The chevron drops a panel below the bar with three columns: Results, Preview, and Recent. The popover remembers whether details were open. Settings opens in the same space.

**Eyedropper.** Pick foreground or background from anywhere on the screen, including a browser or Figma. The popover closes while the loupe is up, then opens again with the color. The pick is converted to sRGB before the ratio is calculated. `NSColorSampler` is what makes that reliable. A SwiftUI menu bar extra closes when the sampler starts and does not come back on its own, so this app uses `NSStatusItem` and an `NSPopover` instead. With the popover open, Control-Option-F picks the foreground and Control-Option-B picks the background. The eyedropper tooltip shows that shortcut.

**Hex fields.** `#RGB`, `#RGBA`, `#RRGGBB`, and `#RRGGBBAA` work with or without `#`. So do `rgb()` and `rgba()`, with commas or spaces, optional percents, and a slash alpha. Six-digit and eight-digit hex, and a complete `rgb()`, update the ratio as you type. A short form such as `#FC4` waits until the field loses focus, so it does not jump to `#FFCC44` while you are still typing. A paste applies immediately.

**Swap.** The arrow between the fields exchanges foreground and background.

**Ratio and badge.** WCAG 2.x relative luminance, sRGB, shown to two decimals. The display is truncated, never rounded up, so a ratio of 4.497 shows as 4.49 and a failing pair never displays as 4.50. Pass and fail use the full ratio. The badge is AAA at 7 or above, AA at 4.5 or above, AA Large at 3 or above, and Fail below 3. AA Large is a qualified pass (amber). The Results headline says the size where the pair passes. The WCAG list has three rows: AA text (4.5:1), AAA text (7:1), and UI components (3:1). Each text row shows Pass, Large only, or Fail, and the minimum size (`any size`, `18 pt+ or 14 pt+ bold`, or `not at any size`). The UI components row covers icons, borders, and focus rings. Numbers are joined to their units with no-break spaces so `18` never wraps away from `pt`. Large text, in WCAG, is 18 pt regular or 14 pt bold, including those sizes. Semibold is not bold. Bold means weight 700 or heavier.

**Preview.** The sample text is the colored field. Set a size as a number with the pt or px toggle, or type `14px` or `10.5pt`. Weight is Regular, Semibold, or Bold. The line under the controls says whether that exact size and weight passes AA and AAA. With Semibold selected it adds that semibold counts as regular. CSS pixels are points times 96/72, so 18 pt is 24 px and 14 pt is 18.67 px. SwiftUI draws font sizes in CSS pixels, so an 18 pt sample is drawn at 24.

**Recent.** The last 8 pairs. A swapped pair is its own entry. A pair is saved when you leave a field, swap, pick from the screen, or choose a recent pair.

**Shortcut.** The default is Control-Option-C. It is a Carbon hotkey, so it does not ask for Accessibility access. In Settings, click the shortcut and press a new one. Control, Option, or Command has to be part of it. Shift alone is not enough. Esc cancels. Delete with no modifier clears it. Turn the shortcut off with the Menu bar shortcut switch.

**Launch at login.** Uses `SMAppService` (macOS 13). It works for the `.app` bundle. If macOS holds the change for approval, Settings says to allow Contrasterific under System Settings, General, Login Items.

Translucent colors are flattened before the ratio. Foreground is placed over the background. A translucent background is placed over white, because the backdrop behind it is unknown. The flattened color is quantized to 8-bit sRGB, so the ratio matches the hex you copy.

## App icon

The icon is an Icon Composer file, `App/AppIcon.icon`, with Liquid Glass turned off so it renders flat. The back group holds the pink half, the halftone dots and the ink border. The front group holds the circle and the ink lines. The border, ring and diagonal share one stroke weight. The border follows the outline macOS cuts icons to, so it stays the same width all the way around. Xcode builds the fallback for macOS 13 to 15 from the same file. The earlier PNG icon set is kept in `design/LegacyAppIcon.appiconset` for reference and is not part of the build.

## Screen Recording

The eyedropper usually does not need Screen Recording permission. The app still includes a purpose string (`NSScreenCaptureUsageDescription`) in case macOS asks, or in case the loupe is black. The string tells you the sampled pixel stays on your Mac.

If the loupe is black, allow Contrasterific under System Settings, Privacy & Security, Screen & System Audio Recording (older macOS calls this Screen Recording). Quit the app and open it again.

## Tests

From the repo root, with Swift 5.9 or later:

```bash
swift test
```

That runs on a Mac and on Linux. The tests cover the ratio (including the 3.91 sample pair), the pass thresholds, hex and `rgb()` parsing, copy format, the size line and WCAG row notes, preview sizes such as `14px` and `10.5pt`, and recent pairs.

`make test` is the same command. `make build-app` calls `scripts/package-app.sh`.

## Layout

| Path | What it is |
| --- | --- |
| `Sources/ContrastCore` | Ratio, parsing, copy format, type-size guidance, recent pairs |
| `Tests/ContrastCoreTests` | XCTest target for that library |
| `App/Sources` | Menu bar app |
| `App/Info.plist` | `LSUIElement`, bundle id `com.jacobmcdaniel.contrasterific`, version 1.0.0 |
| `Contrasterific.xcodeproj` | App target. It links the local ContrastCore package |
| `docs/` | Browser mockups of the popover and Settings |


## What this machine could not verify

ContrastCore tests passed on Linux (Swift 6.0.3, 39 tests). App sources were syntax-checked with `swiftc -parse` only. AppKit and SwiftUI are not installed here, so the app target was not type-checked and was not run.

Still to confirm in Xcode on a Mac:

- The project builds, signs, and runs
- The icon is in the menu bar and absent from the Dock
- The bar and details panel in light and dark, including a short screen where the content scrolls
- The popover resizing between the bar alone and the bar with details
- The eyedropper, including sRGB conversion and the popover closing and reopening
- Clipboard copy, the Copied state, and the format toggles
- Control-Option-C, and recording a new shortcut
- Launch at login from a real `.app`

## License

Copyright (C) 2026 Jacob McDaniel.

Contrasterific is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 of the License. See [LICENSE](LICENSE) for the full text.
