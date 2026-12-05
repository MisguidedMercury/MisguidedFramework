# Misguided qtile

The desktop on Romina and Midra: qtile on Wayland with a top bar, rofi menus,
dunst notifications, the Foot terminal and a theme switcher, logging in
through LightDM. Adapted
from [JustAGuyLinux's qtile setup](https://codeberg.org/Justaguylinux)
(GPL-2.0, see `_config/LICENSE`) for NixOS and this flake.

| File | What it is |
|------|------------|
| `qtile.nix` | `misguided.qtile`: the session, the tools and services, `~/.config/qtile` |
| `greeter.nix` | `misguided.greeter`: LightDM (GTK greeter) over `Wallpapers/firewatch.jpg` |
| `_config/` | the qtile config, linked read-only to `~/.config/qtile` (`_config/foot/foot.ini` -> `~/.config/foot/foot.ini`) |

`misguided.desktop` includes `misguided.qtile`, which includes the greeter.

## Changing it

Edit `_config/` and `mcli switch`. `~/.config/qtile` comes from the Nix store,
so edits there don't stick. To try something first, in a window inside the
running session:

```bash
nix develop ~/MisguidedFramework#qtile
qtile check -c modules/aspects/misguided/qtile/_config/config.py
qtile start -b wayland -c modules/aspects/misguided/qtile/_config/config.py
```

## Keys

`Super + /` lists every keybind, read from `config.py`. The main ones:

| Keys | |
|------|---|
| `Super + Return` / `Space` | Foot / app launcher |
| `Super + e` / `b` / `f` | Zed / Firefox / Thunar |
| `Super + Shift + t` | theme switcher |
| `Super + x` | power menu |
| `Super + Tab` / `y` | next layout / layout menu |
| `Super + s` / `Shift + s` | screenshot: screen / region (into `~/Screenshots`) |
| `Super + 1-9, 0, -, =` | groups 1-12 (`+ Shift` moves the window) |
| `Super + Shift + r` | restart qtile |

## Themes

14 themes: aura, catppuccin, dracula, eldritch, everforest, github_dark,
gruvbox, kanagawa, monokai, moonfly, nord, retro, rose_pine, tokyo_night.
GitHub Dark is the default, over `firewatch.jpg`; the LightDM login screen
shows the same wallpaper in the same GTK theme.

To change a theme's wallpaper: put the picture in `Wallpapers/`, `git add` it,
set `wallpaper = <file>` in `_config/themes/<theme>/theme.conf`, `mcli switch`,
then re-apply the theme you're on with `~/.config/qtile/scripts/thememenu -f
<theme>` (the menu skips the current one). The login screen's is `background`
in `greeter.nix`.

A theme is a folder in `_config/themes/`: `theme.conf` (GTK, icons,
wallpaper, dunst), `colors.ini` (the bar), `colors.rasi` (rofi) and
`foot.ini` (the terminal's colors; new Foot windows take them, open ones keep
theirs). Wallpapers
come from `~/Pictures/Wallpapers` (the repo's `Wallpapers/`). Themes that name a
picture that isn't there keep the current wallpaper.

What the switcher writes lives in `~/.local/state/misguided-qtile/`. Delete
that folder and the next login or `mcli switch` starts again from GitHub Dark.
It also writes `~/.config/gtk-3.0/settings.ini`, `~/.xsettingsd` and
`~/.themes/misguided-<theme>/` (Thunar's background).

## Wayland (and X11)

The session is qtile's Wayland backend; LightDM starts "Qtile (Wayland)". X
apps (Steam, older tools) run through Xwayland. A host can choose otherwise:

```nix
den.hosts.x86_64-linux.Midra.settings.misguided.qtile.backend = "both"; # "wayland" | "x11" | "both"
```

`config.py` branches on the backend (`WAYLAND`): on Wayland the tray is
StatusNotifier, `Super + Shift + r` reloads the config (Wayland can't restart
in place), input settings live in `wl_input_rules`, screenshots use grim +
slurp, and monitors are arranged with `wdisplays`. picom, xsettingsd, arandr
and randr-watch are X11-only. Foot is Wayland-only, so an X11 session uses
xterm.
