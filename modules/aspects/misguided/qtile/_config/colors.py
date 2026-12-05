# The active theme's palette. ~/.config/qtile is read-only (it comes from the
# Nix store), so the theme switcher (scripts/thememenu) copies the chosen
# theme's colors.ini into the state folder, ~/.local/state/misguided-qtile/,
# before it restarts qtile. A missing file or key falls back to GitHub Dark,
# the default theme.

import configparser
import os

STATE_DIR = os.path.expanduser("~/.local/state/misguided-qtile")

DEFAULTS = {
    "background": "#0d1117",
    "background-alt": "#2f363d",
    "foreground": "#d0d7de",
    "primary": "#58a6ff",
    "secondary": "#bc8cff",
    "alert": "#f85149",
    "disabled": "#4e5b55",
    "border": "#30363d",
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
