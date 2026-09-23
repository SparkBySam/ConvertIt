# ConvertIt — Mac App Store listing copy

Paste these into App Store Connect. Version target: **1.2.0 (6)**.

## App identity

| Field | Value |
|--------|--------|
| **Bundle ID** | `sparkcustomer.com.Convert-It` |
| **SKU** | `convertit-macos` |
| **Primary language** | English (U.S.) |
| **Platform** | macOS |
| **Price** | Free |

### Name (App Store Connect listing name)

**Do not use “Mac” / “macOS” / “iPhone” / “Apple” in the app name** (Guideline 5.2.5).  
“ConvertIt for Mac” was rejected for this reason.

Try in order until Connect accepts one:

1. **ConvertIt by Spark** ← preferred
2. **ConvertIt — Conversions**
3. **Spark ConvertIt**
4. **ConvertIt Menu Bar**

Installed app display name can stay **ConvertIt** (Xcode product name). Do **not** change the Bundle ID.

Subtitle (30 characters max), recommended:

```
One hotkey. Every conversion.
```

(30 chars exactly with the period.)

Alternates if needed:

```
Units, media & currency
Menu bar converter
```

---

## Promotional text (170 chars, optional, editable anytime)

```
New in 1.2: Power, Angle, Frequency & Number Base conversions — plus smarter history that won’t spam entries while you type.
```

---

## Description

Avoid “Mac” / “macOS” / “Apple” as branding in name **and** description where possible (5.2.5). Compatibility can stay factual and minimal.

```
ConvertIt is a menu bar utility for instant conversions — always one hotkey away.

TYPE OR GUIDE
• Quick mode: type natural conversions like “72f to c”, “100 usd to eur”, or “255 to hex”
• Guided mode: pick a category and units from menus
• 18 categories: temperature, distance, weight, volume, data size, speed, area, pressure, energy, power, angle, frequency, number base, fuel economy, time zones, currency, percentage, and tip

LIVE CURRENCY
• Exchange rates via Frankfurter (European Central Bank reference rates)
• Rates cached locally for 24 hours — works offline on the last cache

MEDIA TOOLS
• Batch convert images, video, and audio
• Spreadsheet conversion: CSV, TSV, and Excel (XLSX)
• Batch rename with pattern tokens ({name}, {n}, {nn}, {ext})

BUILT FOR YOUR FLOW
• Customizable global hotkey (default ⌃⌥⌘⇧C)
• Launch at Login
• Recents and pins
• System Services: convert selected text or media files
• Privacy-first: conversions run on your device — no account, no analytics SDK in the app

ConvertIt is part of the Spark Suite.
https://sparksuiteapps.com

This software uses code of FFmpeg licensed under the LGPLv2.1. Corresponding source:
https://convertitapp.com/legal/ffmpeg-source
```

---

## Keywords (100 characters max, comma-separated, no spaces after commas preferred)

```
converter,unit,currency,temperature,media,ffmpeg,menu bar,hotkey,rename,hex,batch,image,video
```

(Count carefully in Connect; trim if over 100.)

---

## Support / Marketing / Privacy URLs

| Field | URL |
|--------|-----|
| Support | https://convertitapp.com/support/ |
| Marketing | https://convertitapp.com |
| Privacy Policy | https://convertitapp.com/privacy/ |

---

## What’s New (1.2.0)

```
• New categories: Power, Angle, Frequency, and Number Base
• More distance & weight units (cm, mm, yards, nautical miles, stones, tons)
• Smarter recent history — typing no longer creates junk partial entries
```

---

## Age rating

Answer the questionnaire honestly. Expected outcome for ConvertIt: **4+**  
No unrestricted web, no gambling, no mature content, no violence.

---

## App Privacy (nutrition labels)

**Data Not Collected** for the ConvertIt app.

Notes for the questionnaire:
- No tracking
- No account
- Currency rates: contacted via Frankfurter; no user identity attached (not “collected” by you for advertising)
- Website analytics do **not** belong on the app privacy form

---

## Export compliance / encryption

Choose that the app uses encryption **only** for HTTPS (standard exemption).  
You typically do **not** need a CCATS for Frankfurter HTTPS only.

---

## Copyright

```
Copyright © 2026 Sam Parker. All rights reserved.
```

---

## Review Notes (critical for menu bar apps)

```
ConvertIt is a menu bar utility (LSUIElement — no Dock icon by default).

HOW TO OPEN
1. After install, look for ConvertIt in the menu bar, or press the hotkey:
   Control-Option-Command-Shift-C (⌃⌥⌘⇧C)
2. Or open ConvertIt from Launchpad / Applications — it installs a status item.
3. Settings gear (top-right of the panel) → About for version and licenses.
4. Launch at Login is optional in Settings.

WHAT TO TRY
• Convert tab → Guided: Temperature 72 °F → °C
• Quick mode: type “100 km to mi” or “255 to hex”
• Media → Convert: drop an image and convert to JPEG/PNG
• Media → Rename: drop files and apply a {name}-{n} pattern

THIRD-PARTY
Bundled FFmpeg is LGPL (no GPL/nonfree). Source:
https://convertitapp.com/legal/ffmpeg-source
Currency rates: Frankfurter API (frankfurter.dev), ECB reference rates.

Demo account: none required.
```

---

## Screenshots to upload

From `AppStore/screenshots/` (2880×1800, RGB, no alpha):

1. `01-convert-temperature.png` — primary
2. `02-media-convert.png`
3. `03-media-rename.png`

Optional later: Quick mode, About, Settings — regenerate with `generate-screenshots.py` after capturing new panel PNGs into `convertit-site/`.

## Icon

- `AppStore/icon/AppIcon-1024-opaque.png` — use if Connect asks for a 1024 marketing icon without transparency  
- Xcode asset catalog already has the full AppIcon set for the binary
