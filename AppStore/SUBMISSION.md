# Mac App Store submission checklist

Everything you need for ConvertIt **1.2.0** lives in this `AppStore/` folder plus Xcode.

## Before you start

- [ ] Apple Developer Program active (paid)
- [ ] Agreements signed in App Store Connect (Paid Apps / Free Apps as applicable)
- [ ] Trader status / tax / banking completed if Connect prompts you
- [ ] Decide listing name (ConvertIt is taken) — see [METADATA.md](METADATA.md)

## Assets (ready)

| Asset | Path | Spec |
|--------|------|------|
| Screenshots (3) | `screenshots/*.png` | 2880×1800, RGB, no alpha |
| Icon 1024 opaque | `icon/AppIcon-1024-opaque.png` | For Connect if asked |
| Listing copy | [METADATA.md](METADATA.md) | Name, description, keywords, review notes |

Regenerate screenshots after new panel captures:

```bash
cd AppStore
source .venv/bin/activate   # or: .venv/bin/python
python generate-screenshots.py
```

## Create the app record

1. [App Store Connect](https://appstoreconnect.apple.com) → **My Apps** → **+** → **New App**
2. Platforms: **macOS**
3. Name: try **ConvertIt by Spark** (never use “Mac” / “macOS” in the name — see METADATA)
4. Bundle ID: **sparkcustomer.com.Convert-It**
5. SKU: `convertit-macos`
6. Fill Pricing (Free), Age Rating, Privacy (**Data Not Collected**), URLs from METADATA

## Upload the binary (Mac App Store signing)

Website DMGs use **Developer ID**. The store needs a **separate** App Store export.

### Option A — Xcode Organizer (simplest)

1. Open `Convert It.xcodeproj`
2. Product → Archive (My Mac / Any Mac)
3. Organizer → select archive → **Distribute App**
4. Choose **App Store Connect** → Upload
5. Wait for processing (email / Activity tab)

### Option B — CLI from an archive

```bash
# Export + upload (uses Scripts/ExportOptions-mas.plist)
xcodebuild -exportArchive \
  -archivePath "$HOME/Library/Developer/Xcode/Archives/.../Convert It.xcarchive" \
  -exportPath ~/Desktop/ConvertIt-mas-export \
  -exportOptionsPlist "Scripts/ExportOptions-mas.plist"
```

Note: the archive you already used for the website DMG is fine to re-export for MAS **if** you distribute via Organizer as App Store Connect (signing is chosen at export time). Prefer a fresh Archive right before upload.

## Attach build + media

1. App Store Connect → your app → version **1.2.0**
2. Select the processed build
3. Upload screenshots in order: 01 → 02 → 03
4. Paste Description, Keywords, What’s New, Review Notes from METADATA
5. Confirm Privacy Policy URL: https://convertitapp.com/privacy/

## Submit for review

- [ ] Review notes include how to open a menu bar app (hotkey)
- [ ] FFmpeg LGPL + source URL mentioned
- [ ] No demo account required
- [ ] Submit

## After approval

- [ ] Verify listing name + screenshots on the Mac App Store
- [ ] Keep website DMG channel for non-MAS users (or add Sparkle later)
- [ ] Tag git `v1.2.0` when you push app sources

## Common rejection avoiders

1. **Can’t find the app** — menu bar / hotkey must be in Review Notes  
2. **Screenshots wrong size** — must be 16:10 Mac sizes (ours are 2880×1800)  
3. **Privacy mismatch** — app must stay “no analytics SDK”  
4. **Name conflict** — don’t fight for exact “ConvertIt”; use a variant  

## File map

```
AppStore/
├── METADATA.md                 ← paste into Connect
├── SUBMISSION.md               ← this checklist
├── generate-screenshots.py
├── screenshots/                ← upload these
├── icon/
└── .venv/                      ← local only (gitignored)

Scripts/ExportOptions-mas.plist ← App Store Connect upload
Scripts/ExportOptions.plist     ← Developer ID / website (unchanged)
```
