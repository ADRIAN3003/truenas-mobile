#!/usr/bin/env python3
"""Makes the App Store Connect header images in docs/app-store/header/.

  header-5244x2950.png   16:9
  header-3840x1646.png   wider
  header-3840x2560.png   3:2, for the Search Results slot (also 1920x1280;
                         5244x2950 serves both slots)

The icon and name sit in a narrow middle column so they stay in view however
the store crops the header; the phones on each side are decoration. The phones are the plain screenshots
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
    """Icon and name in the middle, a phone on each side.

    The store crops these images (the search result card and the product page
    header show different slices of the middle), so everything that matters
    is in a column about 36% of the width, and the phones are only decoration.
    """
    w, h = size
    canvas = gradient(size, (26, 167, 236), (0, 85, 150)).convert("RGBA")
    draw = ImageDraw.Draw(canvas)
    # Name: as wide as the middle column allows, but not taller than the
    # image can take.
    col = w * 0.36
    name_size = round(min(h * 0.17, col / 6.6))
    name_font = font("Bold", name_size)
    while draw.textlength("NAS Companion", font=name_font) > col:
        name_size -= 4
        name_font = font("Bold", name_size)
    sub_size = round(name_size * 0.52)
    isz = round(name_size * 1.9)
    gap = round(name_size * 0.28)
    total = isz + gap + name_size + round(gap * 0.6) + sub_size
    # The product page covers the bottom of the header and the buttons cover
    # the top, so the header sizes carry the text higher than the 3:2 ones.
    y = round(h * (0.38 if w / h > 1.6 else 0.5) - total / 2)
    icon = Image.open(ICON).convert("RGB").resize((isz, isz), Image.LANCZOS)
    canvas.alpha_composite(rounded(icon, round(isz * 0.22)), ((w - isz) // 2, y))
    y += isz + gap
    tw = draw.textlength("NAS Companion", font=name_font)
    draw.text(((w - tw) / 2, y), "NAS Companion", font=name_font, fill="white")
    y += name_size + round(gap * 0.6)
    sub_font = font("Medium", sub_size)
    tw = draw.textlength("for TrueNAS", font=sub_font)
    draw.text(((w - tw) / 2, y), "for TrueNAS", font=sub_font, fill=(214, 238, 255))
    # Phones: light on the left, dark on the right, partly off the edges.
    ph = round(h * 0.7)
    pw = round(ph * 1206 / 2436)
    top = (h - ph) // 2
    phone(canvas, "1-dashboard", round(w * 0.16) - pw // 2, top, ph)
    phone(canvas, "5-dashboard-dark", round(w * 0.84) - pw // 2, top, ph)
    return canvas.convert("RGB")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for size in SIZES:
        make(size).save(OUT / f"header-{size[0]}x{size[1]}.png", optimize=True)
        print(size)


if __name__ == "__main__":
    main()
