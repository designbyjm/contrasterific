<p align="center">
  <img src="docs/icon-512.png" width="160" height="160" alt="Contrasterific app icon">
</p>

<h1 align="center">Contrasterific</h1>

<p align="center">
  <strong>A WCAG contrast checker that lives in your Mac&rsquo;s menu bar.</strong><br>
  Pick two colors and the bar paints itself in your pair, with the ratio and the verdict right&nbsp;there.
</p>

<p align="center">
  <a href="https://github.com/designbyjm/contrasterific/releases/latest/download/Contrasterific.zip"><img src="https://img.shields.io/badge/Download_for_macOS-FF2E93?style=for-the-badge&logo=apple&logoColor=white" alt="Download for macOS"></a>
</p>

<p align="center">
  macOS 13 or later &middot; Free &middot; Open source (GPL&#8209;3.0) &middot; <a href="https://github.com/designbyjm/contrasterific/releases">All releases</a>
</p>

<p align="center">
  <img src="docs/screenshot-bar-pass-light.png" width="860" alt="The Contrasterific bar under the menu bar, painted yellow on violet, showing AAA and a ratio of 8.50 to 1">
</p>

## Why Contrasterific

Most contrast checkers make you open a website, paste two hex codes, and squint at a table. Contrasterific is one click away in the menu bar, and the answer is the first thing you see.

- **The bar is the preview.** It paints itself in the background color and draws the ratio in the text color, so you see the contrast, not just a number.
- **Answers by text size.** Three rows (AA text, AAA text, UI components), each with Pass, Large only or Fail and the smallest size that passes.
- **Pick from anywhere.** The eyedropper samples any pixel on screen, in a browser, Figma or anywhere else, and converts it to sRGB first.
- **Honest numbers.** Ratios are rounded down, so a pair that fails never shows as 4.50.
- **Live type preview.** Set the size in pt or px and the weight, and it tells you whether that exact text passes.
- **Built for flow.** A global shortcut (Control&#8209;Option&#8209;C), one&#8209;click hex copy, swap, and your last 8&nbsp;pairs.

## Pass or fail, at a glance

When a pair passes, the bar says so in the pair itself. Yellow on violet clears AAA at every&nbsp;size.

<p align="center">
  <img src="docs/screenshot-bar-pass-dark.png" width="860" alt="The Contrasterific bar in dark mode, yellow on violet, AAA at 8.50 to 1">
</p>

When it fails, the ratio nearly disappears into the background, and the details panel shows exactly what&nbsp;breaks.

<p align="center">
  <img src="docs/screenshot-fail-light.png" width="860" alt="Contrasterific details panel for gray 777777 on 888888 at 1.26 to 1: AA text, AAA text and UI components all fail">
</p>

<p align="center">
  <img src="docs/screenshot-fail-dark.png" width="860" alt="The same failing pair in dark mode">
</p>

## Install

1. [Download Contrasterific.zip](https://github.com/designbyjm/contrasterific/releases/latest/download/Contrasterific.zip) and unzip it.
2. Drag **Contrasterific.app** into your **Applications** folder.
3. Open it. macOS will say it can&rsquo;t verify the app. Click **Done**.
4. Open **System Settings, Privacy &amp; Security**, scroll down, and click **Open Anyway** next to Contrasterific. Enter your password and click **Open**.
5. Look for the Contrasterific icon in your menu bar, or press **Control&#8209;Option&#8209;C**.

Steps 3 and 4 happen only once. This build is not yet notarized by Apple, so macOS asks you to approve it the first&nbsp;time.

## How it checks

Contrasterific uses the WCAG 2.x relative luminance formula in sRGB.

| Check | Ratio needed | Notes |
| --- | --- | --- |
| AA text | 4.5:1 | 3:1 is enough for large text |
| AAA text | 7:1 | 4.5:1 is enough for large text |
| UI components | 3:1 | Icons, borders and focus rings |

Large text means 18&nbsp;pt (24&nbsp;px) and up, or 14&nbsp;pt (18.67&nbsp;px) and up in bold. Semibold counts as regular. Translucent colors are flattened before the ratio is&nbsp;calculated.

## Build it yourself

You need Xcode 15 or later.

```bash
git clone https://github.com/designbyjm/contrasterific.git
cd contrasterific
open Contrasterific.xcodeproj   # then press Run
swift test                      # contrast math tests, on macOS or Linux
```

How the app is put together, and every behavior in detail, is in [DEVELOPMENT.md](DEVELOPMENT.md).

## License

Copyright &copy; 2026 Jacob McDaniel. Contrasterific is free software under the [GNU General Public License v3](LICENSE).
