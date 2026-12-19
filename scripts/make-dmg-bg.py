#!/usr/bin/env python3
"""Generate the Notchi.dmg Finder window background (1× and 2× Retina).

Logical window size: 720 × 560 points.
Outputs:
  scripts/dmg-background.png      (720 × 560)
  scripts/dmg-background@2x.png   (1440 × 1120)

Icon slots (must stay clear of text):
  Notchi.app   centered at (205, 130)
  Applications centered at (515, 130)
  Arrow        centered at (360, 130)

Instruction card (y ≈ 215..538) shows two crisp macOS UI mockups
side by side so first-time open steps are visually obvious.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT_DIR = Path(__file__).resolve().parent

# Logical (1×) canvas
W, H = 720, 560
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
BLUE_SOFT = (219, 234, 254)  # #DBEAFE
BLUE_OUTLINE = (37, 99, 235)  # #2563EB
GREEN = (16, 185, 129)  # #10B981
ARROW = (156, 163, 175)  # #9CA3AF
PILL_BG = (248, 250, 252)  # #F8FAFC
PILL_BORDER = (226, 232, 240)  # #E2E8F0
CODE = (15, 118, 110)  # teal for terminal command
ALERT_BG = (252, 252, 253)
SIDEBAR_BG = (246, 246, 248)
SIDEBAR_ACTIVE = (232, 240, 254)
BTN_GRAY = (242, 242, 247)
BTN_GRAY_TEXT = (110, 110, 115)
WARNING = (255, 149, 0)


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
        "card_header": f(semibold, 14),
        "mock_label": f(semibold, 11),
        "alert_title": f(semibold, 11),
        "alert_body": f(regular, 9),
        "btn": f(medium, 10),
        "btn_em": f(semibold, 10),
        "sidebar": f(regular, 8.5),
        "sidebar_em": f(semibold, 8.5),
        "settings_h": f(semibold, 10),
        "settings_body": f(regular, 8.5),
        "cue": f(regular, 8),
        "pill": f(regular, 10.5),
        "code": f(mono, 10.5),
        "footer": f(regular, 10),
        "badge": f(semibold, 8),
    }


def vertical_gradient(
    size: tuple[int, int], stops: list[tuple[float, tuple[int, int, int]]]
) -> Image.Image:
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
                color = tuple(
                    int(round(c0[j] + (c1[j] - c0[j]) * local)) for j in range(3)
                )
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
    draw.rounded_rectangle(
        (x0, cy - thickness / 2, x1, cy + thickness / 2),
        radius=thickness / 2,
        fill=ARROW,
    )
    tip = cx + length / 2
    points = [
        (tip, cy),
        (tip - head, cy - head * 0.72),
        (tip - head * 0.72, cy),
        (tip - head, cy + head * 0.72),
    ]
    draw.polygon(points, fill=ARROW)


def draw_flow_arrow(draw: ImageDraw.ImageDraw, cx: float, cy: float, scale: int) -> None:
    """Larger step connector arrow between the two mockup cards."""
    length = 22 * scale
    thickness = max(2, int(2.2 * scale))
    head = 8 * scale
    x0 = cx - length / 2
    x1 = cx + length / 2 - head * 0.3
    draw.rounded_rectangle(
        (x0, cy - thickness / 2, x1, cy + thickness / 2),
        radius=thickness / 2,
        fill=BLUE,
    )
    tip = cx + length / 2
    points = [
        (tip, cy),
        (tip - head, cy - head * 0.7),
        (tip - head * 0.7, cy),
        (tip - head, cy + head * 0.7),
    ]
    draw.polygon(points, fill=BLUE)


def draw_shield(draw: ImageDraw.ImageDraw, x: float, y: float, size: float) -> None:
    """Small blue shield with a green checkmark accent."""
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
    shadow = (box[0] + 1, box[1] + 2, box[2] + 1, box[3] + 3)
    od.rounded_rectangle(shadow, radius=radius, fill=(15, 23, 42, 18))
    od.rounded_rectangle(
        box,
        radius=radius,
        fill=(*fill, 255),
        outline=(*border, 255),
        width=int(border_width),
    )
    composed = Image.alpha_composite(base.convert("RGBA"), overlay)
    base.paste(composed.convert("RGB"))


def draw_warning_icon(
    draw: ImageDraw.ImageDraw, cx: float, cy: float, size: float
) -> None:
    """Compact warning triangle used in the Gatekeeper alert mockup."""
    half = size / 2
    points = [
        (cx, cy - half * 0.95),
        (cx + half * 0.95, cy + half * 0.7),
        (cx - half * 0.95, cy + half * 0.7),
    ]
    draw.polygon(points, fill=WARNING)
    # Exclamation
    bar_w = max(1, int(size * 0.12))
    draw.rounded_rectangle(
        (cx - bar_w / 2, cy - size * 0.28, cx + bar_w / 2, cy + size * 0.08),
        radius=bar_w / 2,
        fill=WHITE,
    )
    r = max(1, int(size * 0.08))
    draw.ellipse((cx - r, cy + size * 0.18, cx + r, cy + size * 0.18 + 2 * r), fill=WHITE)


def draw_pointer_badge(
    draw: ImageDraw.ImageDraw,
    x: float,
    y: float,
    fonts: dict[str, ImageFont.FreeTypeFont],
    scale: int,
) -> None:
    """Subtle 'click here' pointer badge near the highlighted Done button."""
    label = "Click"
    pad_x, pad_y = 5 * scale, 2.5 * scale
    bb = draw.textbbox((0, 0), label, font=fonts["badge"])
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    box = (x, y, x + tw + pad_x * 2 + 10 * scale, y + th + pad_y * 2)
    draw.rounded_rectangle(box, radius=6 * scale, fill=BLUE)
    # Mini cursor tip
    tip_x = x + pad_x + 2 * scale
    tip_y = y + (box[3] - box[1]) / 2
    draw.polygon(
        [
            (tip_x, tip_y - 4 * scale),
            (tip_x + 6 * scale, tip_y),
            (tip_x, tip_y + 4 * scale),
            (tip_x + 2 * scale, tip_y),
        ],
        fill=WHITE,
    )
    draw.text(
        (x + pad_x + 9 * scale, y + pad_y - bb[1]),
        label,
        font=fonts["badge"],
        fill=WHITE,
    )


def draw_not_opened_mockup(
    base: Image.Image,
    box: tuple[float, float, float, float],
    fonts: dict[str, ImageFont.FreeTypeFont],
    scale: int,
) -> None:
    """Left card: mini macOS 'Notchi Not Opened' alert with Done highlighted."""
    draw_rounded_card(
        base,
        box,
        radius=12 * scale,
        fill=WHITE,
        border=BORDER,
        border_width=max(1, scale),
    )
    draw = ImageDraw.Draw(base)
    x0, y0, x1, y1 = box
    pad = 10 * scale

    # Step label
    draw.text(
        (x0 + pad, y0 + 8 * scale),
        "1. Click Done",
        font=fonts["mock_label"],
        fill=CHARCOAL,
    )

    # Inner alert window
    alert = (
        x0 + pad,
        y0 + 28 * scale,
        x1 - pad,
        y1 - 10 * scale,
    )
    draw.rounded_rectangle(
        alert,
        radius=10 * scale,
        fill=ALERT_BG,
        outline=BORDER,
        width=max(1, scale),
    )

    # Warning icon + title
    icon_cx = alert[0] + 18 * scale
    icon_cy = alert[1] + 22 * scale
    draw_warning_icon(draw, icon_cx, icon_cy, 18 * scale)

    title = '"Notchi" Not Opened'
    draw.text(
        (alert[0] + 34 * scale, alert[1] + 12 * scale),
        title,
        font=fonts["alert_title"],
        fill=CHARCOAL,
    )

    body_lines = [
        "Apple could not verify",
        '"Notchi" is free of malware',
        "that may harm your Mac.",
    ]
    by = alert[1] + 34 * scale
    for line in body_lines:
        draw.text(
            (alert[0] + 34 * scale, by),
            line,
            font=fonts["alert_body"],
            fill=MUTED,
        )
        by += 11 * scale

    # Buttons row
    btn_h = 22 * scale
    btn_y = alert[3] - btn_h - 12 * scale
    trash_w = 88 * scale
    done_w = 58 * scale
    gap = 8 * scale
    trash_x = alert[0] + 12 * scale
    done_x = alert[2] - 12 * scale - done_w

    # Move to Trash (muted)
    draw.rounded_rectangle(
        (trash_x, btn_y, trash_x + trash_w, btn_y + btn_h),
        radius=6 * scale,
        fill=BTN_GRAY,
    )
    tb = draw.textbbox((0, 0), "Move to Trash", font=fonts["btn"])
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    draw.text(
        (
            trash_x + (trash_w - tw) / 2 - tb[0],
            btn_y + (btn_h - th) / 2 - tb[1],
        ),
        "Move to Trash",
        font=fonts["btn"],
        fill=BTN_GRAY_TEXT,
    )

    # Done (highlighted blue outline/pill)
    draw.rounded_rectangle(
        (done_x - 2 * scale, btn_y - 2 * scale, done_x + done_w + 2 * scale, btn_y + btn_h + 2 * scale),
        radius=8 * scale,
        outline=BLUE_OUTLINE,
        width=max(2, int(1.5 * scale)),
    )
    draw.rounded_rectangle(
        (done_x, btn_y, done_x + done_w, btn_y + btn_h),
        radius=6 * scale,
        fill=BLUE_SOFT,
    )
    db = draw.textbbox((0, 0), "Done", font=fonts["btn_em"])
    dw, dh = db[2] - db[0], db[3] - db[1]
    draw.text(
        (
            done_x + (done_w - dw) / 2 - db[0],
            btn_y + (btn_h - dh) / 2 - db[1],
        ),
        "Done",
        font=fonts["btn_em"],
        fill=BLUE_OUTLINE,
    )

    # Pointer badge above Done
    draw_pointer_badge(
        draw,
        done_x + done_w / 2 - 18 * scale,
        btn_y - 16 * scale,
        fonts,
        scale,
    )


def draw_privacy_settings_mockup(
    base: Image.Image,
    box: tuple[float, float, float, float],
    fonts: dict[str, ImageFont.FreeTypeFont],
    scale: int,
) -> None:
    """Right card: mini System Settings → Privacy & Security with Open Anyway."""
    draw_rounded_card(
        base,
        box,
        radius=12 * scale,
        fill=WHITE,
        border=BORDER,
        border_width=max(1, scale),
    )
    draw = ImageDraw.Draw(base)
    x0, y0, x1, y1 = box
    pad = 10 * scale

    draw.text(
        (x0 + pad, y0 + 8 * scale),
        "2. Open System Settings → Privacy & Security",
        font=fonts["mock_label"],
        fill=CHARCOAL,
    )

    # Inner settings window
    win = (x0 + pad, y0 + 28 * scale, x1 - pad, y1 - 10 * scale)
    draw.rounded_rectangle(
        win,
        radius=9 * scale,
        fill=WHITE,
        outline=BORDER,
        width=max(1, scale),
    )

    # Sidebar
    sidebar_w = 72 * scale
    sidebar = (win[0], win[1], win[0] + sidebar_w, win[3])
    # Clip-ish sidebar fill with rounded left corners via rectangle
    draw.rectangle(
        (sidebar[0] + 1, sidebar[1] + 1, sidebar[2], sidebar[3] - 1),
        fill=SIDEBAR_BG,
    )
    # Active row
    active_y = sidebar[1] + 28 * scale
    draw.rounded_rectangle(
        (
            sidebar[0] + 4 * scale,
            active_y,
            sidebar[2] - 4 * scale,
            active_y + 28 * scale,
        ),
        radius=5 * scale,
        fill=SIDEBAR_ACTIVE,
    )
    # Sidebar labels
    labels = [
        (sidebar[1] + 10 * scale, "General", False),
        (active_y + 8 * scale, "Privacy &\nSecurity", True),
        (active_y + 40 * scale, "Focus", False),
    ]
    for ly, text, active in labels:
        font = fonts["sidebar_em"] if active else fonts["sidebar"]
        fill = BLUE_OUTLINE if active else MUTED
        for i, line in enumerate(text.split("\n")):
            draw.text(
                (sidebar[0] + 8 * scale, ly + i * 9 * scale),
                line,
                font=font,
                fill=fill,
            )

    # Divider
    draw.line(
        [(sidebar[2], win[1] + 4 * scale), (sidebar[2], win[3] - 4 * scale)],
        fill=BORDER,
        width=max(1, scale),
    )

    # Content pane
    cx = sidebar[2] + 10 * scale
    draw.text(
        (cx, win[1] + 8 * scale),
        "Privacy & Security",
        font=fonts["settings_h"],
        fill=CHARCOAL,
    )

    # Scroll cue
    cue = "↓ Scroll to bottom"
    cb = draw.textbbox((0, 0), cue, font=fonts["cue"])
    cue_w = cb[2] - cb[0] + 10 * scale
    cue_x = win[2] - 10 * scale - cue_w
    draw.rounded_rectangle(
        (cue_x, win[1] + 8 * scale, cue_x + cue_w, win[1] + 20 * scale),
        radius=5 * scale,
        fill=PILL_BG,
        outline=PILL_BORDER,
        width=max(1, scale),
    )
    draw.text(
        (cue_x + 5 * scale, win[1] + 9 * scale),
        cue,
        font=fonts["cue"],
        fill=MUTED,
    )

    # Blocked message block
    msg_y = win[1] + 36 * scale
    msg_box = (cx, msg_y, win[2] - 10 * scale, win[3] - 12 * scale)
    draw.rounded_rectangle(
        msg_box,
        radius=7 * scale,
        fill=PILL_BG,
        outline=PILL_BORDER,
        width=max(1, scale),
    )

    draw.text(
        (msg_box[0] + 8 * scale, msg_box[1] + 8 * scale),
        '"Notchi" was blocked to',
        font=fonts["settings_body"],
        fill=CHARCOAL,
    )
    draw.text(
        (msg_box[0] + 8 * scale, msg_box[1] + 19 * scale),
        "protect your Mac.",
        font=fonts["settings_body"],
        fill=CHARCOAL,
    )

    # Open Anyway highlighted
    btn_h = 20 * scale
    btn_w = 78 * scale
    btn_x = msg_box[2] - 8 * scale - btn_w
    btn_y = msg_box[3] - 8 * scale - btn_h

    draw.rounded_rectangle(
        (
            btn_x - 2 * scale,
            btn_y - 2 * scale,
            btn_x + btn_w + 2 * scale,
            btn_y + btn_h + 2 * scale,
        ),
        radius=7 * scale,
        outline=BLUE_OUTLINE,
        width=max(2, int(1.5 * scale)),
    )
    draw.rounded_rectangle(
        (btn_x, btn_y, btn_x + btn_w, btn_y + btn_h),
        radius=5 * scale,
        fill=BLUE_SOFT,
    )
    ob = draw.textbbox((0, 0), "Open Anyway", font=fonts["btn_em"])
    ow, oh = ob[2] - ob[0], ob[3] - ob[1]
    draw.text(
        (
            btn_x + (btn_w - ow) / 2 - ob[0],
            btn_y + (btn_h - oh) / 2 - ob[1],
        ),
        "Open Anyway",
        font=fonts["btn_em"],
        fill=BLUE_OUTLINE,
    )


def wrap_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont,
    max_w: float,
) -> list[str]:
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

    # --- Header ---
    draw_centered_text(draw, "Install Notchi", 28 * scale, fonts["title"], CHARCOAL, width)
    draw_centered_text(
        draw, "Drag Notchi into Applications", 46 * scale, fonts["subtitle"], GRAY, width
    )

    # --- Arrow between icon slots ---
    # Keep (205, 130) and (515, 130) clear for 96×96 icons + labels.
    draw_arrow(draw, 360 * scale, 130 * scale, scale)

    # --- Instruction card (y ≈ 215..538) ---
    card = (24 * scale, 215 * scale, 696 * scale, 538 * scale)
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
    header_y = 228 * scale
    shield_size = 15 * scale
    header_text = "First time opening Notchi?"
    hb = draw.textbbox((0, 0), header_text, font=fonts["card_header"])
    hw = hb[2] - hb[0]
    gap = 7 * scale
    total = shield_size + gap + hw
    hx = (width - total) / 2
    draw_shield(draw, hx, header_y - shield_size * 0.1, shield_size)
    draw.text(
        (
            hx + shield_size + gap,
            header_y - (hb[3] - hb[1]) / 2 - hb[1] + shield_size * 0.3,
        ),
        header_text,
        font=fonts["card_header"],
        fill=CHARCOAL,
    )

    # Two mockup cards side by side
    mock_top = 250 * scale
    mock_bottom = 420 * scale
    left_box = (40 * scale, mock_top, 330 * scale, mock_bottom)
    right_box = (390 * scale, mock_top, 680 * scale, mock_bottom)

    draw_not_opened_mockup(image, left_box, fonts, scale)
    draw = ImageDraw.Draw(image)
    draw_flow_arrow(draw, 360 * scale, (mock_top + mock_bottom) / 2, scale)
    draw_privacy_settings_mockup(image, right_box, fonts, scale)
    draw = ImageDraw.Draw(image)

    # Terminal alternative pill
    pill_label = "Or in Terminal:  "
    pill_code = "xattr -cr /Applications/Notchi.app"
    label_w = draw.textlength(pill_label, font=fonts["pill"])
    code_w = draw.textlength(pill_code, font=fonts["code"])
    pad_x, pad_y = 12 * scale, 7 * scale
    pill_w = label_w + code_w + pad_x * 2
    pill_h = 26 * scale
    pill_x = (width - pill_w) / 2
    pill_y = 432 * scale
    draw.rounded_rectangle(
        (pill_x, pill_y, pill_x + pill_w, pill_y + pill_h),
        radius=8 * scale,
        fill=PILL_BG,
        outline=PILL_BORDER,
        width=max(1, scale),
    )
    text_y = pill_y + (pill_h - 11 * scale) / 2
    draw.text((pill_x + pad_x, text_y), pill_label, font=fonts["pill"], fill=MUTED)
    draw.text(
        (pill_x + pad_x + label_w, text_y),
        pill_code,
        font=fonts["code"],
        fill=CODE,
    )

    # Trust footer
    footer = (
        "Why? Early-access builds show this before Apple notarization. "
        "Notchi is 100% open source, runs locally, and collects zero telemetry."
    )
    max_text_w = 640 * scale
    y = 472 * scale
    for line in wrap_text(draw, footer, fonts["footer"], max_text_w):
        fb = draw.textbbox((0, 0), line, font=fonts["footer"])
        fw = fb[2] - fb[0]
        draw.text(((width - fw) / 2, y), line, font=fonts["footer"], fill=MUTED)
        y += 13 * scale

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
