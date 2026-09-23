# App Review response — Guideline 2.1 Information Needed

Paste into the App Store Connect **Resolution Center** reply, and copy the same text into
**App Review Information → Notes** for future submissions.

Attach a screen recording with the reply (or upload via Resolution Center attachment).

---

## Screen recording checklist (do this first)

Record on a **physical Mac** running a current macOS (not only a VM).

Suggested ~60–90 second flow:

1. **Launch** ConvertIt from Applications / Launchpad (show the menu bar status item appear).
2. Open via **hotkey** ⌃⌥⌘⇧C (Control-Option-Command-Shift-C) — say this aloud or show Settings.
3. **Guided convert:** Temperature 72 °F → °C (or similar).
4. Switch to **Quick mode** (Settings if needed) and type `100 km to mi` or `255 to hex`.
5. **Media → Convert:** drop a small PNG/JPEG and convert to another format.
6. **Media → Rename** (optional, 10 sec): show pattern tokens briefly.
7. Open **Settings** (gear) → briefly show hotkey / Launch at Login → **About**.

Not applicable (skip in video; state in text): no accounts, no UGC, no IAP/paid features.

QuickTime: File → New Screen Recording → record the menubar + panel area.

---

## Reply text (copy everything below the fence — ~2600 chars)

```
Thank you for reviewing ConvertIt for Mac (sparkcustomer.com.Convert-It, v1.2.0 build 5). First submission from this account. Screen recording on a physical Mac is attached.

1) SCREEN RECORDING
Attached. Starts by launching the app, then: Media Convert (file to a different format); Media Rename (batch rename of converted + original files); unit conversions including temperature; Settings (menu bar icons); About.

N/A for this app: no accounts/login/deletion; no user-generated content; no paid features or IAP — free app.

2) PURPOSE AND AUDIENCE
ConvertIt is a macOS menu bar utility for instant unit/currency conversions and lightweight batch media convert/rename.

Problem: quick conversions (temp, distance, currency, hex, time zones, etc.) and simple batch media work usually mean opening a heavyweight app or browser.

Value: one hotkey opens a compact panel; type phrases like "72f to c" or use Guided menus; batch convert/rename files. On-device, privacy-first, no account.

Audience: general Mac users, students, travelers, creators. Spark Suite (sparksuiteapps.com). Site: https://convertitapp.com

3) SETUP / MAIN FEATURES
• Install → open once from Applications/Launchpad.
• LSUIElement menu bar app (no Dock icon by default). Use the ConvertIt status item, or hotkey Control-Option-Command-Shift-C (⌃⌥⌘⇧C).
• Hotkey customizable in Settings (gear). Optional Launch at Login.
• Accessibility may be needed for the hotkey: System Settings → Privacy & Security → Accessibility.
• Demo login: none. Sample files: any local image/media is enough.

Review path (matches recording): launch → Media Convert → Media Rename → temp/other conversions → Settings (icons) → About.

4) EXTERNAL SERVICES
• Frankfurter (api.frankfurter.app) — ECB reference FX rates over HTTPS; cached ~24h locally; no user identity sent.
• Bundled LGPL FFmpeg as local subprocess for some media work. Source: https://convertitapp.com/legal/ffmpeg-source
• On-device Apple frameworks (AVFoundation, SwiftUI/AppKit).
• No auth, payments, ads, analytics SDKs, or AI services in the app.

5) REGIONS
Same features worldwide. No region-locked content. Currency uses the same Frankfurter/ECB feed (initial fetch needs network; cached rates work offline).

6) REGULATED / THIRD-PARTY
Not a regulated-industry app. FFmpeg under LGPLv2.1 with corresponding source/notices:
https://convertitapp.com/legal/ffmpeg-source
https://convertitapp.com/legal/lgpl-2.1/
No other protected material needing credentials.

Support: https://convertitapp.com/support/
Privacy: https://convertitapp.com/privacy/
help@convertitapp.com

Happy to answer follow-ups. Thank you.
```

---

## After you reply

1. Resolution Center → attach the `.mov` / `.mp4` recording + paste the reply.
2. Copy the same reply into **App Information / version → App Review Information → Notes**.
3. If Connect asks you to resubmit, use **Add for Review** again after the reply (follow whatever button the Resolution Center shows — often “Reply” alone is enough for Information Needed).
