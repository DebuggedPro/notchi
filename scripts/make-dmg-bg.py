#!/usr/bin/env python3
"""Generate the Notchi.dmg Finder window background (1× and 2× Retina).

Logical window size: 680 × 480 points.
Outputs:
  scripts/dmg-background.png      (680 × 480)
  scripts/dmg-background@2x.png   (1360 × 960)

Icon slots (must stay clear of text):
  Notchi.app   centered at (185, 135)
  Applications centered at (495, 135)
  Arrow        centered at (340, 135)
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = Path(__file__).resolve().parent

# Logical (1×) canvas
W, H = 680, 480
SCALE = 2  # render at Retina, then downscale for 1×

# Colors matching Notchi website aesthetic
SKY = (239, 246, 255)  # #EFF6FF
WHITE = (255, 255, 255)
PEACH = (255, 247, 237)  # #FFF7ED
CHARCOAL = (29, 29, 31)  # #1D1D1F
GRAY = (75, 85, 99)  # #4B5563
MUTED = (107, 114, 128)  # #6B7280
BORDER = (229, 231, 235)  # #E5E7EB
CARD_BG = (255, 255, 255)
BLUE = (59, 130, 246)  # #3B82F6
GREEN = (16, 185, 129)  # #10B981
ARROW = (156, 163, 175)  # #9CA3AF
PILL_BG = (248, 250, 252)  # #F8FAFC
PILL_BORDER = (226, 232, 240)  # #E2E8F0
CODE = (15, 118, 110)  # teal for terminal command


def _find_font(names: list[str]) -> str | None:
    search_dirs = [
        Path("/usr/share/fonts/truetype/macos"),
        Path("/usr/share/fonts/truetype/inter"),
        Path("/usr/share/fonts/truetype/dejavu"),
        Path("/usr/share/fonts/truetype/liberation"),
        Path("/Library/Fonts"),
        Path("/System/Library/Fonts"),
        Path("/System/Library/Fonts/Supplemental"),
        Path.home() / "Library/Fonts",
    ]
    for directory in search_dirs:
        if not directory.is_dir():
            continue
        for name in names:
            candidate = directory / name
            if candidate.is_file():
                return str(candidate)
    return None


def load_fonts(scale: int) -> dict[str, ImageFont.FreeTypeFont]:
    regular = _find_font(
        [
            "Inter-Regular.ttf",
            "Inter.ttf",
            "DejaVuSans.ttf",
            "LiberationSans-Regular.ttf",
            "Helvetica.ttc",
        ]
    )
    medium = _find_font(
        [
            "Inter-Medium.ttf",
            "Inter-SemiBold.ttf",
            "DejaVuSans.ttf",
            "LiberationSans-Regular.ttf",
        ]
    )
    semibold = _find_font(
        [
            "Inter-SemiBold.ttf",
            "Inter-Bold.ttf",
            "DejaVuSans-Bold.ttf",
            "LiberationSans-Bold.ttf",
        ]
    )
    bold = _find_font(
        [
            "Inter-Bold.ttf",
            "DejaVuSans-Bold.ttf",
            "LiberationSans-Bold.ttf",
        ]
    )
    mono = _find_font(
        [
            "DejaVuSansMono.ttf",
            "LiberationMono-Regular.ttf",
            "SFMono-Regular.otf",
            "Menlo.ttc",
        ]
    )

    if not regular or not bold:
        raise SystemExit(
            "No suitable sans-serif fonts found. Install Inter, DejaVu, or Liberation."
        )

    medium = medium or regular
    semibold = semibold or bold
    mono = mono or regular

    def f(path: str, size_pt: float) -> ImageFont.FreeTypeFont:
        return ImageFont.truetype(path, int(round(size_pt * scale)))

    return {
        "title": f(bold, 22),
        "subtitle": f(regular, 13),
        "card_header": f(semibold, 15),
        "step": f(regular, 12.5),
        "step_em": f(medium, 12.5),
        "pill": f(regular, 11),
        "code": f(mono, 11),
        "footer": f(regular, 10.5),
    }


def vertical_gradient(size: tuple[int, int], stops: list[tuple[float, tuple[int, int, int]]]) -> Image.Image:
    width, height = size
    image = Image.new("RGB", size)
    pixels = image.load()
    assert pixels is not None
    stops = sorted(stops, key=lambda s: s[0])
    for y in range(height):
        t = y / max(1, height - 1)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t0 <= t <= t1 or i == len(stops) - 2:
                local = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
                local = max(0.0, min(1.0, local))
                color = tuple(int(round(c0[j] + (c1[j] - c0[j]) * local)) for j in range(3))
                for x in range(width):
                    pixels[x, y] = color
                break
    return image


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    cy: float,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int],
    canvas_w: int,
) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (canvas_w - tw) / 2 - bbox[0]
    y = cy - th / 2 - bbox[1]
    draw.text((x, y), text, font=font, fill=fill)


def draw_arrow(draw: ImageDraw.ImageDraw, cx: float, cy: float, scale: int) -> None:
    """Minimal chevron/arrow pointing left → right, centered at (cx, cy)."""
    length = 38 * scale
    thickness = max(2, int(2.5 * scale))
    head = 10 * scale
    x0 = cx - length / 2
    x1 = cx + length / 2 - head * 0.35
    # Shaft
    draw.rounded_rectangle(
        (x0, cy - thickness / 2, x1, cy + thickness / 2),
        radius=thickness / 2,
        fill=ARROW,
    )
    # Head
    tip = cx + length / 2
    points = [
        (tip, cy),
        (tip - head, cy - head * 0.72),
        (tip - head * 0.72, cy),
        (tip - head, cy + head * 0.72),
    ]
    draw.polygon(points, fill=ARROW)


def draw_shield(draw: ImageDraw.ImageDraw, x: float, y: float, size: float) -> None:
    """Small blue shield with a green checkmark accent."""
    # Shield body
    w, h = size, size * 1.15
    path = [
        (x + w * 0.5, y),
        (x + w, y + h * 0.18),
        (x + w * 0.92, y + h * 0.55),
        (x + w * 0.5, y + h),
        (x + w * 0.08, y + h * 0.55),
        (x, y + h * 0.18),
    ]
    draw.polygon(path, fill=BLUE)
    # Checkmark
    cx, cy = x + w * 0.5, y + h * 0.48
    s = size * 0.22
    draw.line(
        [(cx - s * 1.1, cy), (cx - s * 0.15, cy + s * 0.9), (cx + s * 1.25, cy - s * 0.85)],
        fill=WHITE,
        width=max(2, int(size * 0.14)),
        joint="curve",
    )


def draw_rounded_card(
    base: Image.Image,
    box: tuple[float, float, float, float],
    radius: float,
    fill: tuple[int, int, int],
    border: tuple[int, int, int],
    border_width: float,
) -> None:
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    # Soft shadow
    shadow = (
        box[0] + 1,
        box[1] + 2,
        box[2] + 1,
        box[3] + 3,
    )
    od.rounded_rectangle(shadow, radius=radius, fill=(15, 23, 42, 18))
    od.rounded_rectangle(box, radius=radius, fill=(*fill, 255), outline=(*border, 255), width=int(border_width))
    composed = Image.alpha_composite(base.convert("RGBA"), overlay)
    base.paste(composed.convert("RGB"))


def render(scale: int) -> Image.Image:
    width, height = W * scale, H * scale
    fonts = load_fonts(scale)

    image = vertical_gradient(
        (width, height),
        [
            (0.0, SKY),
            (0.42, WHITE),
            (1.0, PEACH),
        ],
    )
    draw = ImageDraw.Draw(image)

    # --- Header (y = 22..52 logical) ---
    draw_centered_text(draw, "Install Notchi", 30 * scale, fonts["title"], CHARCOAL, width)
    draw_centered_text(
        draw, "Drag Notchi into Applications", 48 * scale, fonts["subtitle"], GRAY, width
    )

    # --- Arrow between icon slots (icons themselves are Finder overlays) ---
    # Keep (185, 135) and (495, 135) completely clear for 96×96 icons + labels.
    draw_arrow(draw, 340 * scale, 135 * scale, scale)

    # --- Instruction card (x = 34..646, y = 225..458) ---
    card = (34 * scale, 225 * scale, 646 * scale, 458 * scale)
    draw_rounded_card(
        image,
        card,
        radius=14 * scale,
        fill=CARD_BG,
        border=BORDER,
        border_width=max(1, scale),
    )
    draw = ImageDraw.Draw(image)

    # Card header with shield
    header_y = 242 * scale
    shield_size = 16 * scale
    header_text = "First time opening Notchi?"
    hb = draw.textbbox((0, 0), header_text, font=fonts["card_header"])
    hw = hb[2] - hb[0]
    gap = 8 * scale
    total = shield_size + gap + hw
    hx = (width - total) / 2
    draw_shield(draw, hx, header_y - shield_size * 0.15, shield_size)
    draw.text(
        (hx + shield_size + gap, header_y - (hb[3] - hb[1]) / 2 - hb[1] + shield_size * 0.35),
        header_text,
        font=fonts["card_header"],
        fill=CHARCOAL,
    )

    # Steps
    left = 52 * scale
    max_text_w = 580 * scale

    def wrap(text: str, font: ImageFont.FreeTypeFont, max_w: float) -> list[str]:
        words = text.split()
        lines: list[str] = []
        current = ""
        for word in words:
            trial = word if not current else f"{current} {word}"
            if draw.textlength(trial, font=font) <= max_w:
                current = trial
            else:
                if current:
                    lines.append(current)
                current = word
        if current:
            lines.append(current)
        return lines or [text]

    y = 272 * scale
    step1 = '1. If macOS shows "Notchi" Not Opened, click Done.'
    for line in wrap(step1, fonts["step"], max_text_w):
        draw.text((left, y), line, font=fonts["step"], fill=CHARCOAL)
        y += 18 * scale

    y += 6 * scale
    step2_lines = [
        '2. Open System Settings → Privacy & Security, scroll to the bottom,',
        '   and click Open Anyway next to "Notchi" was blocked.',
    ]
    for line in step2_lines:
        draw.text((left, y), line, font=fonts["step"], fill=CHARCOAL)
        y += 18 * scale

    # Terminal alternative pill
    y += 10 * scale
    pill_label = "Or in Terminal:  "
    pill_code = "xattr -cr /Applications/Notchi.app"
    label_w = draw.textlength(pill_label, font=fonts["pill"])
    code_w = draw.textlength(pill_code, font=fonts["code"])
    pad_x, pad_y = 14 * scale, 8 * scale
    pill_w = label_w + code_w + pad_x * 2
    pill_h = 28 * scale
    pill_x = (width - pill_w) / 2
    draw.rounded_rectangle(
        (pill_x, y, pill_x + pill_w, y + pill_h),
        radius=8 * scale,
        fill=PILL_BG,
        outline=PILL_BORDER,
        width=max(1, scale),
    )
    text_y = y + (pill_h - 12 * scale) / 2
    draw.text((pill_x + pad_x, text_y), pill_label, font=fonts["pill"], fill=MUTED)
    draw.text(
        (pill_x + pad_x + label_w, text_y),
        pill_code,
        font=fonts["code"],
        fill=CODE,
    )

    # Trust footer
    y = 420 * scale
    footer = (
        "Why? Early-access builds show this before Apple notarization. "
        "Notchi is 100% open source, runs locally, and collects zero telemetry."
    )
    for line in wrap(footer, fonts["footer"], max_text_w):
        fb = draw.textbbox((0, 0), line, font=fonts["footer"])
        fw = fb[2] - fb[0]
        draw.text(((width - fw) / 2, y), line, font=fonts["footer"], fill=MUTED)
        y += 14 * scale

    return image


def main() -> None:
    retina = render(SCALE)
    retina_path = OUT_DIR / "dmg-background@2x.png"
    retina.save(retina_path, "PNG", optimize=True)
    print(f"Wrote {retina_path} ({retina.size[0]}×{retina.size[1]})")

    standard = retina.resize((W, H), Image.Resampling.LANCZOS)
    standard_path = OUT_DIR / "dmg-background.png"
    standard.save(standard_path, "PNG", optimize=True)
    print(f"Wrote {standard_path} ({standard.size[0]}×{standard.size[1]})")


if __name__ == "__main__":
    main()
