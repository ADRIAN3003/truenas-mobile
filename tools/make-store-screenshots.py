#!/usr/bin/env python3
"""Makes captioned App Store screenshots in docs/app-store/marketing/.

Takes the plain screenshots in docs/app-store/<device>/ (from
`SCREENSHOTS=1 flutter test test/screenshots --update-goldens --plain-name
'app store'`) and puts each on the brand gradient under a short headline, at
the same pixel size. App Store search results show the first three, so the
order below matters. Same look as the Google Play feature graphic.

  python3 tools/make-store-screenshots.py

Needs Pillow. Fonts: Roboto from the Flutter SDK ($FLUTTER_ROOT), else DejaVu.
No TrueNAS logo anywhere: it is iXsystems' trademark.
"""
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "docs" / "app-store"
OUT = SRC / "marketing"

# (source file, headline). The first three show in search results.
SLIDES = [
    ("1-dashboard", "Your NAS at a glance"),
    ("3-apps", "Manage apps and VMs"),
    ("7-data-protection-dark", "Backups under control"),
    ("2-storage", "Pools, disks and snapshots"),
    ("4-shares", "Shares in a few taps"),
    ("5-dashboard-dark", "Light and dark"),
]
DEVICES = ["iphone-6.3", "iphone", "ipad"]


def font(size: int) -> ImageFont.FreeTypeFont:
    flutter = os.environ.get("FLUTTER_ROOT", "")
    for path in (
        f"{flutter}/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def gradient(size, top, bottom):
    w, h = size
    small = Image.new("RGB", (64, 64))
    px = small.load()
    for y in range(64):
        for x in range(64):
            t = min(1.0, max(0.0, (y / 64) * 0.8 + (x / 64) * 0.2))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
    return small.resize(size, Image.BICUBIC)


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *img.size), radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def make(device: str, name: str, headline: str) -> Image.Image:
    shot = Image.open(SRC / device / f"{name}.png").convert("RGB")
    w, h = shot.size
    # The empty status bar gap at the top is cropped off; the frame has none.
    shot = shot.crop((0, 48 if device == "ipad" else 186, w, h))
    canvas = gradient((w, h), (26, 167, 236), (0, 85, 150)).convert("RGBA")
    # The screenshot takes 80% of the width, at the bottom; the headline sits
    # in the space above it.
    sw = round(w * 0.8)
    sh = round(sw * shot.height / shot.width)
    x, y = (w - sw) // 2, h - sh - round(h * 0.04)
    radius = round(min(w, h) * 0.05)
    screen = rounded(shot.resize((sw, sh), Image.LANCZOS), radius)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x, y + 20, x + sw, y + sh + 20), radius, fill=(0, 20, 50, 140)
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(w * 0.012)))
    edge = round(w * 0.006)
    border = Image.new("RGBA", (sw + 2 * edge, sh + 2 * edge), (255, 255, 255, 255))
    canvas.alpha_composite(rounded(border, radius + edge), (x - edge, y - edge))
    canvas.alpha_composite(screen, (x, y))
    draw = ImageDraw.Draw(canvas)
    size = round(h * (0.058 if w > h else 0.04))
    f = font(size)
    while draw.textlength(headline, font=f) > w * 0.9:
        size -= 4
        f = font(size)
    tw = draw.textlength(headline, font=f)
    draw.text(((w - tw) / 2, (y - size) / 2 - size * 0.1), headline, font=f, fill="white")
    return canvas.convert("RGB")


def main():
    for device in DEVICES:
        out = OUT / device
        out.mkdir(parents=True, exist_ok=True)
        for i, (name, headline) in enumerate(SLIDES, 1):
            make(device, name, headline).save(out / f"{i}-{name.split('-', 1)[1]}.png")
        print(device, "done")


if __name__ == "__main__":
    main()
