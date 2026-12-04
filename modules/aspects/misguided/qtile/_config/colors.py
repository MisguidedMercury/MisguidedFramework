# The active theme's palette. ~/.config/qtile is read-only (it comes from the
# Nix store), so the theme switcher (scripts/thememenu) copies the chosen
# theme's colors.ini into the state folder, ~/.local/state/misguided-qtile/,
# before it restarts qtile. A missing file or key falls back to Misguided.

import configparser
import os

STATE_DIR = os.path.expanduser("~/.local/state/misguided-qtile")

DEFAULTS = {
    "background": "#0c1131",
    "background-alt": "#28275e",
    "foreground": "#e6dcef",
    "primary": "#fd8a20",
    "secondary": "#b98ce0",
    "alert": "#ff5c7a",
    "disabled": "#4f3265",
    "border": "#352a5f",
}


def load_colors():
    ini = configparser.ConfigParser()
    ini.read(os.path.join(STATE_DIR, "colors.ini"))
    c = dict(DEFAULTS)
    if ini.has_section("colors"):
        c.update(ini["colors"])

    # the slots config.py indexes
    colors = [[v, v] for v in (
        c["background"],      # [0] background
        c["background-alt"],  # [1] background-alt
        c["foreground"],      # [2] foreground
        c["primary"],         # [3] focus: window border, current group
        c["secondary"],       # [4] second accent
        c["disabled"],        # [5] disabled
        c["primary"],         # [6] accent
        c["secondary"],       # [7] second accent
        c["border"],          # [8] border
        c["alert"],           # [9] alert
        c["alert"],           # [10] urgent
    )]
    return colors, c["background"], c["foreground"], c["primary"], c["disabled"]


def load_wallpaper():
    """The theme's wallpaper (a link the theme switcher keeps in the state
    folder), or None to leave the screen as it is"""
    path = os.path.join(STATE_DIR, "wallpaper")
    return path if os.path.exists(path) else None
