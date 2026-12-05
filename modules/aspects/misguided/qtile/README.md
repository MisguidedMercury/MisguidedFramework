# Misguided qtile

The desktop on Romina and Midra: qtile with a top bar, rofi menus, dunst
notifications, picom and a theme switcher, logging in through LightDM. Adapted
from [JustAGuyLinux's qtile setup](https://codeberg.org/Justaguylinux)
(GPL-2.0, see `_config/LICENSE`) for NixOS and this flake.

| File | What it is |
|------|------------|
| `qtile.nix` | `misguided.qtile`: the session, the tools and services, `~/.config/qtile` |
| `greeter.nix` | `misguided.greeter`: LightDM (GTK greeter) over `Wallpapers/firewatch.jpg` |
| `_config/` | the qtile config, linked read-only to `~/.config/qtile` |

`misguided.desktop` includes `misguided.qtile`, which includes the greeter.

## Changing it

Edit `_config/` and `mcli switch`. `~/.config/qtile` comes from the Nix store,
so edits there don't stick. To try something first:

```bash
nix develop ~/MisguidedFramework#qtile
qtile check -c modules/aspects/misguided/qtile/_config/config.py
Xephyr :2 -screen 1600x900 -resizeable &
DISPLAY=:2 qtile start -c modules/aspects/misguided/qtile/_config/config.py
```

## Keys

`Super + /` lists every keybind, read from `config.py`. The main ones:

| Keys | |
|------|---|
| `Super + Return` / `Space` | kitty / app launcher |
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

A theme is a folder in `_config/themes/`: `theme.conf` (kitty, GTK, icons,
wallpaper, dunst), `colors.ini` (the bar) and `colors.rasi` (rofi). Wallpapers
come from `~/Pictures/Wallpapers` (the repo's `Wallpapers/`). Themes that name a
picture that isn't there keep the current wallpaper.

What the switcher writes lives in `~/.local/state/misguided-qtile/`. Delete
that folder and the next login or `mcli switch` starts again from GitHub Dark.
It also writes `~/.config/gtk-3.0/settings.ini`, `~/.xsettingsd` and
`~/.themes/misguided-<theme>/` (Thunar's background).

## X11 now, Wayland later

The session is X11. On a host, choose which backend(s) to set up for:

```nix
den.hosts.x86_64-linux.Midra.settings.misguided.qtile.backend = "both"; # "x11" | "wayland" | "both"
```

`config.py` already branches on the backend (`WAYLAND`): StatusNotifier instead of
the X tray, `reload_config` instead of restart, input rules, a spare bar per output.
`autostart.sh` skips picom, xsettingsd and randr-watch there, and screenshots
switch to grim + slurp. Still to do for Wayland: a monitor-layout tool in place of
arandr/randr-watch, and checking that each widget behaves on it.
