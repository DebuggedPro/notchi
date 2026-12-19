#!/usr/bin/env python3
"""Original menu-bar icon: black tile, white capsule, celadon dot. Not a third-party mark."""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]


def icon(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    radius = int(size * 0.22)
    draw.rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=(12, 14, 16, 255))
    capsule_w = int(size * 0.46)
    capsule_h = int(size * 0.16)
    x0 = (size - capsule_w) / 2
    y0 = size * 0.22
    draw.rounded_rectangle((x0, y0, x0 + capsule_w, y0 + capsule_h), radius=capsule_h / 2, fill=(245, 246, 244, 255))
    dot = max(3, int(size * 0.075))
    cx = size * 0.5
    cy = size * 0.62
    draw.ellipse((cx - dot, cy - dot, cx + dot, cy + dot), fill=(122, 196, 158, 255))
    return image


def main() -> None:
    mac = ROOT / "macos/Notchi/Assets.xcassets/AppIcon.appiconset"
    phone = ROOT / "ios/Portal/Assets.xcassets/AppIcon.appiconset"
    mac.mkdir(parents=True, exist_ok=True)
    phone.mkdir(parents=True, exist_ok=True)
    for size in (16, 32, 64, 128, 256, 512, 1024):
        icon(size).save(mac / f"icon-{size}.png")
    icon(1024).save(phone / "icon-1024.png")


if __name__ == "__main__":
    main()
