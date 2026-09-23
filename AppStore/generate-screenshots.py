#!/usr/bin/env python3
"""Compose Mac App Store screenshots at 2880×1800 (16:10, no alpha)."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
SITE = ROOT.parent.parent / "convertit-site"
OUT = ROOT / "screenshots"
W, H = 2880, 1800

# ConvertIt brand tokens (match site)
BG_TOP = (12, 12, 14)
BG_BOTTOM = (22, 24, 32)
ACCENT = (17, 97, 218)
TEXT = (240, 240, 240)
TEXT_DIM = (160, 168, 180)

SHOTS = [
    {
        "src": SITE / "ss1.png",
        "file": "01-convert-temperature.png",
        "eyebrow": "ONE HOTKEY AWAY",
        "title": "Convert anything instantly",
        "subtitle": "Units, currency, tips, time zones — type it or pick it.",
    },
    {
        "src": SITE / "ss2.png",
        "file": "02-media-convert.png",
        "eyebrow": "BATCH MEDIA",
        "title": "Convert images, video & audio",
        "subtitle": "Drop a folder. Pick a format. Done — all on your Mac.",
    },
    {
        "src": SITE / "ss3.png",
        "file": "03-media-rename.png",
        "eyebrow": "BATCH RENAME",
        "title": "Rename files with patterns",
        "subtitle": "Tokens like {name}, {n}, and {ext} keep batches tidy.",
    },
]


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/Library/Fonts/Arial.ttf",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size=size)
        except OSError:
            continue
    return ImageFont.load_default()


def gradient_background() -> Image.Image:
    img = Image.new("RGB", (W, H), BG_TOP)
    draw = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        r = int(BG_TOP[0] + (BG_BOTTOM[0] - BG_TOP[0]) * t)
        g = int(BG_TOP[1] + (BG_BOTTOM[1] - BG_TOP[1]) * t)
        b = int(BG_TOP[2] + (BG_BOTTOM[2] - BG_TOP[2]) * t)
        draw.line([(0, y), (W, y)], fill=(r, g, b))
    # Soft accent glow
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([W * 0.55, -200, W * 1.15, 900], fill=(*ACCENT, 40))
    gdraw.ellipse([-400, H * 0.45, 700, H * 1.2], fill=(40, 80, 140, 28))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    return img


def fit_panel(src: Path, max_h: int = 1180) -> Image.Image:
    panel = Image.open(src).convert("RGBA")
    # Scale up for Retina canvas while keeping crisp edges
    scale = min(max_h / panel.height, 2.4)
    new_size = (int(panel.width * scale), int(panel.height * scale))
    panel = panel.resize(new_size, Image.Resampling.LANCZOS)
    # Drop shadow
    shadow = Image.new("RGBA", (panel.width + 80, panel.height + 80), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    sdraw.rounded_rectangle(
        [30, 40, panel.width + 50, panel.height + 60],
        radius=28,
        fill=(0, 0, 0, 120),
    )
    composed = Image.new("RGBA", shadow.size, (0, 0, 0, 0))
    composed.alpha_composite(shadow, (0, 0))
    composed.alpha_composite(panel, (40, 30))
    return composed


def compose(shot: dict) -> Image.Image:
    canvas = gradient_background().convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    eyebrow_f = font(36, bold=True)
    title_f = font(92, bold=True)
    sub_f = font(42, bold=False)

    left = 140
    top = 120
    draw.text((left, top), shot["eyebrow"], fill=ACCENT, font=eyebrow_f)
    draw.text((left, top + 70), shot["title"], fill=TEXT, font=title_f)
    draw.text((left, top + 190), shot["subtitle"], fill=TEXT_DIM, font=sub_f)

    panel = fit_panel(shot["src"])
    px = (W - panel.width) // 2
    py = H - panel.height - 80
    canvas.alpha_composite(panel, (px, py))

    # Flatten to RGB (no alpha) for App Store Connect
    return canvas.convert("RGB")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for shot in SHOTS:
        if not shot["src"].exists():
            raise SystemExit(f"Missing source: {shot['src']}")
        out = OUT / shot["file"]
        img = compose(shot)
        assert img.size == (W, H)
        assert img.mode == "RGB"
        img.save(out, format="PNG", optimize=True)
        print(f"Wrote {out} ({img.size[0]}×{img.size[1]})")


if __name__ == "__main__":
    main()
