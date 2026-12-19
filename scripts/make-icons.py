#!/usr/bin/env python3
"""Generate app icons from the official Notchi app icon (web/public/brand/).

Source: web/public/brand/notchi-app-icon.png (1024×1024 RGBA with transparent
outer corners). macOS icons keep alpha; the iOS master is composited onto an
opaque white RGB canvas (iOS applies its own mask).
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
BRAND_DIR = ROOT / "web/public/brand"
APP_ICON = BRAND_DIR / "notchi-app-icon.png"

MACOS_SIZES = (16, 32, 64, 128, 256, 512, 1024)
IOS_SIZE = 1024


def load_source() -> Image.Image:
    if not APP_ICON.exists():
        raise FileNotFoundError(f"Brand app icon not found: {APP_ICON}")
    return Image.open(APP_ICON).convert("RGBA")


def create_macos_icon(size: int, source: Image.Image) -> Image.Image:
    """Resize the RGBA source with LANCZOS, preserving transparency."""
    return source.resize((size, size), Image.Resampling.LANCZOS)


def create_ios_icon(size: int, source: Image.Image) -> Image.Image:
    """Composite the RGBA source onto an opaque #FFFFFF RGB canvas."""
    scaled = source.resize((size, size), Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", (size, size), (255, 255, 255))
    canvas.paste(scaled, (0, 0), scaled)
    return canvas


def main() -> None:
    mac_dir = ROOT / "macos/Notchi/Assets.xcassets/AppIcon.appiconset"
    ios_dir = ROOT / "ios/Portal/Assets.xcassets/AppIcon.appiconset"
    mac_dir.mkdir(parents=True, exist_ok=True)
    ios_dir.mkdir(parents=True, exist_ok=True)

    source = load_source()
    print(f"Source: {APP_ICON} ({source.size[0]}×{source.size[1]}, {source.mode})")

    for size in MACOS_SIZES:
        icon = create_macos_icon(size, source)
        path = mac_dir / f"icon-{size}.png"
        icon.save(path, "PNG", optimize=True)
        print(f"  macOS: {path.name}")

    ios_icon = create_ios_icon(IOS_SIZE, source)
    ios_path = ios_dir / "icon-1024.png"
    ios_icon.save(ios_path, "PNG", optimize=True)
    print(f"  iOS: {ios_path.name}")

    print("Done. All icons generated from notchi-app-icon.png.")


if __name__ == "__main__":
    main()
