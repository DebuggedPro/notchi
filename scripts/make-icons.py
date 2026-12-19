#!/usr/bin/env python3
"""Generate app icons from the official Notchi logo mark (web/public/brand/)."""

from pathlib import Path
from io import BytesIO

from PIL import Image
import cairosvg


ROOT = Path(__file__).resolve().parents[1]
BRAND_DIR = ROOT / "web/public/brand"
SYMBOL_SVG = BRAND_DIR / "notchi-symbol-primary.svg"

MACOS_SIZES = (16, 32, 64, 128, 256, 512, 1024)
IOS_SIZE = 1024
MACOS_PADDING_RATIO = 0.10


def render_svg_to_png(svg_path: Path, width: int, height: int) -> Image.Image:
    """Render SVG at specified dimensions and return as PIL Image."""
    png_data = cairosvg.svg2png(url=str(svg_path), output_width=width, output_height=height)
    return Image.open(BytesIO(png_data))


def create_macos_icon(size: int, symbol_img: Image.Image) -> Image.Image:
    """Create a macOS app icon with proper padding and rounded-rect background.
    
    macOS icons need ~10% safe margin on the 1024×1024 master, then scale down.
    The icon is a squircle with the logo centered.
    """
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    
    padding = int(size * MACOS_PADDING_RATIO)
    inner_size = size - (2 * padding)
    
    from PIL import ImageDraw
    draw = ImageDraw.Draw(canvas)
    radius = int(size * 0.22)
    draw.rounded_rectangle(
        (padding, padding, size - padding - 1, size - padding - 1),
        radius=radius,
        fill=(10, 10, 12, 255)
    )
    
    symbol_w, symbol_h = symbol_img.size
    aspect = symbol_w / symbol_h
    
    if aspect > 1:
        fit_w = int(inner_size * 0.80)
        fit_h = int(fit_w / aspect)
    else:
        fit_h = int(inner_size * 0.80)
        fit_w = int(fit_h * aspect)
    
    scaled_symbol = symbol_img.resize((fit_w, fit_h), Image.Resampling.LANCZOS)
    
    x = (size - fit_w) // 2
    y = (size - fit_h) // 2
    
    canvas.paste(scaled_symbol, (x, y), scaled_symbol)
    
    return canvas


def create_ios_icon(size: int, symbol_img: Image.Image) -> Image.Image:
    """Create an iOS app icon: full-bleed, opaque (no alpha), 1024×1024.
    
    iOS applies its own corner rounding, so we provide a square opaque image.
    """
    canvas = Image.new("RGB", (size, size), (10, 10, 12))
    
    symbol_w, symbol_h = symbol_img.size
    aspect = symbol_w / symbol_h
    
    fit_w = int(size * 0.75)
    fit_h = int(fit_w / aspect)
    
    if fit_h > size * 0.75:
        fit_h = int(size * 0.75)
        fit_w = int(fit_h * aspect)
    
    scaled_symbol = symbol_img.resize((fit_w, fit_h), Image.Resampling.LANCZOS)
    
    x = (size - fit_w) // 2
    y = (size - fit_h) // 2
    
    canvas_rgba = canvas.convert("RGBA")
    canvas_rgba.paste(scaled_symbol, (x, y), scaled_symbol)
    
    return canvas_rgba.convert("RGB")


def main() -> None:
    mac_dir = ROOT / "macos/Notchi/Assets.xcassets/AppIcon.appiconset"
    ios_dir = ROOT / "ios/Portal/Assets.xcassets/AppIcon.appiconset"
    mac_dir.mkdir(parents=True, exist_ok=True)
    ios_dir.mkdir(parents=True, exist_ok=True)

    if not SYMBOL_SVG.exists():
        raise FileNotFoundError(f"Brand SVG not found: {SYMBOL_SVG}")

    master_size = 2048
    symbol_master = render_svg_to_png(SYMBOL_SVG, master_size, master_size)

    for size in MACOS_SIZES:
        icon = create_macos_icon(size, symbol_master)
        icon.save(mac_dir / f"icon-{size}.png", "PNG", optimize=True)
        print(f"  macOS: icon-{size}.png")

    ios_icon = create_ios_icon(IOS_SIZE, symbol_master)
    ios_icon.save(ios_dir / "icon-1024.png", "PNG", optimize=True)
    print(f"  iOS: icon-1024.png")

    print("Done. All icons generated from official Notchi brand.")


if __name__ == "__main__":
    main()
