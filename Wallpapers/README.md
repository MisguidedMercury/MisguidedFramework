# Wallpapers

Drop images here. On the desktops (Romina, Midra) this folder is linked to
`~/Pictures/Wallpapers` (see `modules/aspects/misguided/desktop.nix`). The qtile
theme switcher (Super + Shift + t) sets each theme's wallpaper from here, by the
`wallpaper =` line in its `theme.conf`; a theme whose picture isn't here keeps the
current one.

`firewatch.jpg` is the default theme's (GitHub Dark) wallpaper and the LightDM
login screen's background (`modules/aspects/misguided/qtile/greeter.nix`).

The folder is copied into the Nix store on every rebuild, so keep it to the
images you actually use, and `git add` new ones — flakes only see tracked files.
