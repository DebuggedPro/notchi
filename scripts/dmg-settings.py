# -*- coding: utf-8 -*-
"""dmgbuild settings for Notchi.dmg (styled Finder install window).

Invoked by scripts/build-dmg.sh as:

    dmgbuild -s scripts/dmg-settings.py \\
        -D app="$STAGING_DIR/Notchi.app" \\
        -D background="$BUILD_DIR/dmg-background.tiff" \\
        "Notchi" dist/Notchi.dmg
"""

from __future__ import annotations

import os

# Volume / packaging
format = "UDZO"
compression_level = 9

app_path = defines.get("app")  # noqa: F821 — injected by dmgbuild -D
if not app_path:
    raise SystemExit("Missing -D app=/path/to/Notchi.app")

files = [app_path]
symlinks = {"Applications": "/Applications"}

# Background: prefer multi-resolution TIFF from tiffutil; PNG also works.
background = defines.get("background", "scripts/dmg-background.png")  # noqa: F821
if not os.path.isabs(background):
    # Resolve relative to the repo root (cwd when build-dmg.sh runs).
    background = os.path.abspath(background)

# Finder window
window_rect = ((200, 120), (680, 480))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False

# Icon view
icon_size = 96
text_size = 13
icon_locations = {
    "Notchi.app": (185, 135),
    "Applications": (495, 135),
}

# Hide .DS_Store / background helpers from the icon view
include_icon_view_settings = True
include_list_view_settings = False
