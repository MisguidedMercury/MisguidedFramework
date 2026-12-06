# Misguided mango

The desktop on Romina and Midra: the [MangoWM](https://github.com/mangowm/mango)
Wayland compositor (dwm's tags and master/stack, with rounded corners and
shadows) with no bar, rofi menus, dunst notifications and kitty, in one
"dusk" palette, logging in through LightDM. Adapted from JustAGuyLinux's
mango-classic (GPL-2.0, see `_config/LICENSE`) for NixOS and mango 0.19.

| File | What it is |
|------|------------|
| `mango.nix` | `misguided.mango`: the session, the tools and services, `~/.config/mango`, the host settings |
| `greeter.nix` | `misguided.greeter`: LightDM (GTK greeter) over the desktop's wallpaper |
| `_icons.nix` | the Colloid-Grey-Dracula-Dark icon build both share |
| `_config/` | the mango config, linked read-only to `~/.config/mango` |

`misguided.desktop` includes `misguided.mango`, which includes the greeter.

## Changing it

Edit `_config/` and `mcli switch`, then `Super + Shift + r` reloads mango in
place (`exec_once` lines in `autostart.conf` wait for the next login).
`~/.config/mango` comes from the Nix store, so edits there don't stick.

```bash
nix develop ~/MisguidedFramework#mango
mango -p          # checks ~/.config/mango, names the file and line of a mistake
```

| File | What |
|------|------|
| `config.conf` | the one file mango reads: kitty's env, then `source=` the rest |
| `look.conf` | borders, gaps, colors, shadows, animations, 12 tags and their layouts |
| `input.conf` | keyboard, touchpad, focus, the hot corner |
| `monitors.conf` | shared monitor settings (a machine's own go in `extraConfig`) |
| `autostart.conf` | wallpaper, dunst, polkit agent, GTK theme, idle |
| `keybinds.conf` | every key, mouse and gesture binding |
| `rules.conf` | floating apps, fullscreen Steam games, home tags, the drop-down terminal |
| `scripts/` | status, help, power, layouts, screenshot, changevolume, idle, gtk-theme |
| `rofi/`, `dunst/`, `kitty/` | the menus, notifications and terminal |

## Per machine

```nix
den.hosts.x86_64-linux.Romina.settings.misguided.mango = {
  wallpaper = ../../../Wallpapers/twilight-cabin.png; # desktop + login screen
  refreshRate = 120; # nearest mode at each screen's current resolution
  extraConfig = ''
    monitor_rule=name:^eDP-1$,scale:1.25
    env=WLR_NO_HARDWARE_CURSORS,1
  '';
};
```

`wallpaper` defaults to `Wallpapers/firewatch.jpg`. `refreshRate` (Romina 120,
Midra 165) runs `scripts/refresh-rate` at login; run it by hand after
plugging in a monitor. `extraConfig` becomes
`~/.config/mango/host.conf`, read after everything else. `wlr-randr` lists
the outputs; `wdisplays` arranges them by dragging.

## No bar

What a bar would show is a key away: `Super + i` (time, tag and layout,
battery, volume, network in one notification), `Super + Tab` or the
bottom-left corner (the overview), `Super + /` (every keybinding). No tray
either: apps that hide to it keep running, and launching them again from
rofi brings them back. Wifi is `Super + Shift + n` (nmtui).

## Keys

| Keys | |
|------|---|
| `Super + Return` / `` ` `` / `Space` | kitty / drop-down kitty / app launcher |
| `Super + e` / `b` / `f` | Zed / Firefox / Thunar |
| `Super + x` | power menu |
| `Super + t` / `Shift + t` | next layout / layout menu |
| `Super + Tab` | overview |
| `Super + q` | close window |
| `Super + h/j/k/l` (`+ Shift` moves) | focus |
| `Super + 1-0, -, =` (`+ Shift` sends) | tags 1-12 |
| `Super + s` / `Shift + s` / `Ctrl + s` | screenshot: screen / region / region to clipboard |
| `Super + Shift + r` / `q` | reload / quit mango |

## Colors

One palette, "dusk", written where each program reads it: `look.conf`
(borders, `0xRRGGBBAA`), `rofi/colors.rasi`, `dunst/dunstrc`,
`kitty/kitty.conf`, and the status popup's two hexes in `scripts/status`.
GTK is Orchis-Grey-Dark with Colloid-Grey-Dracula-Dark icons
(`scripts/gtk-theme`, and the login screen in `greeter.nix`).
