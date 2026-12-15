#!/usr/bin/env python3
"""Makes the App Store Connect header images in docs/app-store/header/.

  header-5244x2950.png   16:9
  header-3840x1646.png   wider
  header-3840x2560.png   3:2, for the Search Results slot (also 1920x1280;
                         5244x2950 serves both slots)

The key content (icon, name, two phones) sits in a centred box so it stays in
view however the store crops the header. The phones are the plain screenshots
from docs/app-store/iphone-6.3 (see make-store-screenshots.py).

  python3 tools/make-store-header.py

Needs Pillow. Fonts: Roboto from the Flutter SDK ($FLUTTER_ROOT), else DejaVu.
No TrueNAS logo anywhere: it is iXsystems' trademark.
"""
import os
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs" / "app-store" / "iphone-6.3"
ICON = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
OUT = ROOT / "docs" / "app-store" / "header"
# Header: 5244x2950 and 3840x1646. Search results: 5244x2950, 3840x2560 and
# 1920x1280 (the 3:2 one is what a search result card shows, so it is made
# a little bolder).
SIZES = [(5244, 2950), (3840, 1646), (3840, 2560), (1920, 1280)]


def font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    flutter = os.environ.get("FLUTTER_ROOT", "")
    for path in (
        f"{flutter}/bin/cache/artifacts/material_fonts/Roboto-{weight}.ttf",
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
            t = min(1.0, max(0.0, (y / 64) * 0.3 + (x / 64) * 0.7))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
    return small.resize(size, Image.BICUBIC)


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *img.size), radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def phone(canvas, name, x, y, height):
    shot = Image.open(SHOTS / f"{name}.png").convert("RGB")
    shot = shot.crop((0, 186, shot.width, shot.height))
    width = round(height * shot.width / shot.height)
    radius = round(width * 0.09)
    edge = max(4, round(width * 0.012))
    screen = rounded(shot.resize((width, height), Image.LANCZOS), radius)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x, y + height * 0.02, x + width, y + height * 1.02), radius, fill=(0, 20, 50, 150)
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(width * 0.03)))
    border = Image.new("RGBA", (width + 2 * edge, height + 2 * edge), (255, 255, 255, 255))
    canvas.alpha_composite(rounded(border, radius + edge), (x - edge, y - edge))
    canvas.alpha_composite(screen, (x, y))
    return width


def make(size) -> Image.Image:
    w, h = size
    canvas = gradient(size, (26, 167, 236), (0, 85, 150)).convert("RGBA")
    box_h = round(min(h * 0.78, w * (0.88 if w / h < 1.6 else 0.8) / 2.25))
    top = (h - box_h) // 2
    ph = box_h  # the front phone is as tall as the box
    pw = round(ph * 1206 / 2436)
    text_w = round(box_h * 1.45)
    total = text_w + round(pw * 1.55)
    left = (w - total) // 2
    # Text block, vertically centred.
    icon = Image.open(ICON).convert("RGB")
    isz = round(box_h * 0.26)
    canvas.alpha_composite(rounded(icon.resize((isz, isz), Image.LANCZOS), round(isz * 0.22)), (left, top + round(box_h * 0.12)))
    draw = ImageDraw.Draw(canvas)
    y = top + round(box_h * 0.12) + isz + round(box_h * 0.06)
    draw.text((left, y), "NAS Companion", font=font("Bold", round(box_h * 0.13)), fill="white")
    y += round(box_h * 0.16)
    draw.text((left, y), "for TrueNAS", font=font("Medium", round(box_h * 0.08)), fill=(214, 238, 255))
    y += round(box_h * 0.13)
    draw.text(
        (left, y),
        "Monitor and manage your servers,\nstorage, apps and shares.",
        font=font("Regular", round(box_h * 0.052)),
        fill="white",
        spacing=round(box_h * 0.02),
    )
    # Two phones, the dark one behind and a little lower.
    px = left + text_w
    phone(canvas, "5-dashboard-dark", px + round(pw * 0.55), top + round(box_h * 0.1), round(ph * 0.9))
    phone(canvas, "1-dashboard", px, top, ph)
    return canvas.convert("RGB")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for size in SIZES:
        make(size).save(OUT / f"header-{size[0]}x{size[1]}.png", optimize=True)
        print(size)


if __name__ == "__main__":
    main()
