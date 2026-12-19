#!/usr/bin/env python3
"""Generate app icons from the official Notchi app icons (web/public/brand/).

Light source: web/public/brand/notchi-app-icon.png
Dark source:  web/public/brand/notchi-app-icon-dark.png

Both brand masters are read-only inputs — this script never overwrites them.
macOS icons are generated from the light master (RGBA preserved).
iOS gets icon-1024.png (light, opaque white canvas) and icon-1024-dark.png
(dark master, opaque #0D0D0F canvas) for iOS 18+ Dark appearance.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
BRAND_DIR = ROOT / "web/public/brand"
APP_ICON_LIGHT = BRAND_DIR / "notchi-app-icon.png"
APP_ICON_DARK = BRAND_DIR / "notchi-app-icon-dark.png"

MACOS_SIZES = (16, 32, 64, 128, 256, 512, 1024)
IOS_SIZE = 1024
IOS_LIGHT_BG = (255, 255, 255)
IOS_DARK_BG = (13, 13, 15)  # #0D0D0F


def load_source(path: Path) -> Image.Image:
    if not path.exists():
        raise FileNotFoundError(f"Brand app icon not found: {path}")
    return Image.open(path).convert("RGBA")


def create_macos_icon(size: int, source: Image.Image) -> Image.Image:
    """Resize the RGBA source with LANCZOS, preserving transparency."""
    return source.resize((size, size), Image.Resampling.LANCZOS)


def create_ios_icon(size: int, source: Image.Image, bg: tuple[int, int, int]) -> Image.Image:
    """Composite the RGBA source onto an opaque RGB canvas."""
    scaled = source.resize((size, size), Image.Resampling.LANCZOS)
    canvas = Image.new("RGB", (size, size), bg)
    canvas.paste(scaled, (0, 0), scaled)
    return canvas


def main() -> None:
    mac_dir = ROOT / "macos/Notchi/Assets.xcassets/AppIcon.appiconset"
    ios_dir = ROOT / "ios/Portal/Assets.xcassets/AppIcon.appiconset"
    mac_dir.mkdir(parents=True, exist_ok=True)
    ios_dir.mkdir(parents=True, exist_ok=True)

    light = load_source(APP_ICON_LIGHT)
    dark = load_source(APP_ICON_DARK)
    print(f"Light: {APP_ICON_LIGHT} ({light.size[0]}×{light.size[1]}, {light.mode})")
    print(f"Dark:  {APP_ICON_DARK} ({dark.size[0]}×{dark.size[1]}, {dark.mode})")

    for size in MACOS_SIZES:
        icon = create_macos_icon(size, light)
        path = mac_dir / f"icon-{size}.png"
        icon.save(path, "PNG", optimize=True)
        print(f"  macOS: {path.name}")

    ios_light = create_ios_icon(IOS_SIZE, light, IOS_LIGHT_BG)
    ios_light_path = ios_dir / "icon-1024.png"
    ios_light.save(ios_light_path, "PNG", optimize=True)
    print(f"  iOS light: {ios_light_path.name}")

    ios_dark = create_ios_icon(IOS_SIZE, dark, IOS_DARK_BG)
    ios_dark_path = ios_dir / "icon-1024-dark.png"
    ios_dark.save(ios_dark_path, "PNG", optimize=True)
    print(f"  iOS dark:  {ios_dark_path.name}")

    print("Done. Light + dark icons generated; brand masters left untouched.")


if __name__ == "__main__":
    main()
