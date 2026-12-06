# Wallpapers

Drop images here. On the desktops (Romina, Midra) this folder is linked to
`~/Pictures/Wallpapers` (see `modules/aspects/misguided/desktop.nix`).

`firewatch.jpg` is the desktop's wallpaper and the LightDM login screen's
background: the default of `settings.misguided.mango.wallpaper`
(`modules/aspects/misguided/mango/mango.nix`). Point a host at another file
here to change both:

```nix
den.hosts.x86_64-linux.Romina.settings.misguided.mango.wallpaper = ../../../Wallpapers/twilight-cabin.png;
```

To try one without rebuilding: `awww img ~/Pictures/Wallpapers/<file> --resize crop`
(until the next login).

The `wallhaven-*`, `bluemountain.jpg` and `twilight-ridge-lighthouse-*` images
come from JustAGuyLinux's wallpapers collection (the branded ones left out).

The folder is copied into the Nix store on every rebuild, so keep it to the
images you actually use, and `git add` new ones — flakes only see tracked files.
