# misguided.qtile — the qtile desktop (Romina, Midra), adapted from
# JustAGuyLinux's qtile setup: a top bar, rofi menus, dunst, picom and a
# theme switcher (Super + Shift + t) whose default theme, Misguided, is taken
# from Wallpapers/twilight-cabin.png. Login screen: misguided.greeter (LightDM,
# with that wallpaper).
#
#   _config/            -> ~/.config/qtile (read-only, from the Nix store)
#   ~/.local/state/misguided-qtile/   what the theme switcher writes
#
# Edit the files in _config/ and rebuild; `nix develop .#qtile` has
# `qtile check` and Xephyr for trying changes in a window first.
#
# Backend: X11 today. `settings.misguided.qtile.backend` on a host picks
# "x11", "wayland" or "both" (which tools get installed; qtile ships both
# sessions, and the login screen preselects "qtile", the X11 one). The config
# already branches on the backend (config.py's WAYLAND), and the Wayland
# tools are installed when it's in use; the X11-only parts (picom,
# xsettingsd, randr-watch, the X tray) simply don't start there.
{ lib, misguided, ... }:
{
  misguided.qtile = {
    includes = [ misguided.greeter ];

    settings.backend = lib.mkOption {
      type = lib.types.enum [
        "x11"
        "wayland"
        "both"
      ];
      default = "x11";
      description = ''
        Which qtile backend(s) this host is set up for: X11, Wayland, or both.
      '';
    };

    nixos =
      { host, pkgs, ... }:
      let
        backend = host.settings.misguided.qtile.backend;
        wayland = backend != "x11";

        # GTK and icon themes the theme switcher's themes name
        orchis = [
          pkgs.orchis-theme
          (pkgs.orchis-theme.override { tweaks = [ "nord" ]; })
          (pkgs.orchis-theme.override { tweaks = [ "dracula" ]; })
        ];
        icons = import ./_icons.nix pkgs;

        # autostart.sh starts the polkit agent by this name on either backend
        polkitAgent = pkgs.writeShellScriptBin "misguided-polkit-agent" ''
          exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1 "$@"
        '';
      in
      {
        # --- the session ---
        services.xserver = {
          enable = true; # LightDM's greeter runs on X, whatever the session
          # Report 96 DPI, not the panel's physical one, so apps that ask the
          # X server (and the login screen) match Firefox's size. config.py's
          # XFT_DPI is the session-side half of this.
          dpi = 96;
          xkb.layout = "us";
          windowManager.qtile.enable = true; # psutil + dbus-fast come with it
        };
        services.displayManager.defaultSession = "qtile";
        services.libinput.enable = true; # touchpads: tap-to-click etc. under X11

        # --- desktop services (a full DE would bring these along) ---
        programs.dconf.enable = true; # gsettings: the dark preference, GTK theme
        security.polkit.enable = true;
        services.accounts-daemon.enable = true;
        services.upower.enable = true;
        services.power-profiles-daemon.enable = lib.mkDefault true; # the power menu's profiles
        services.acpid.enable = true;
        services.avahi = {
          enable = lib.mkDefault true;
          nssmdns4 = true;
        };
        services.gnome.gnome-keyring.enable = true; # unlocked at login by LightDM's PAM
        services.gvfs.enable = true; # Thunar: trash, network shares, phones
        services.udisks2.enable = true;
        services.tumbler.enable = true; # Thunar thumbnails
        hardware.bluetooth.enable = lib.mkDefault true;
        services.blueman.enable = true; # blueman-applet in the tray

        xdg.portal = {
          enable = true;
          extraPortals = [ pkgs.xdg-desktop-portal-gtk ] ++ lib.optional wayland pkgs.xdg-desktop-portal-wlr;
          config.common.default = [ "gtk" ];
        };

        programs.thunar = {
          enable = true;
          plugins = with pkgs; [
            thunar-archive-plugin
            thunar-volman
          ];
        };
        programs.xfconf.enable = true; # Thunar's settings

        # Qt apps: dark, close to the GTK side
        qt = {
          enable = true;
          platformTheme = "gnome";
          style = "adwaita-dark";
        };

        environment.sessionVariables = {
          XCURSOR_THEME = "Adwaita";
          XCURSOR_SIZE = "24";
        };

        fonts.packages = with pkgs; [
          nerd-fonts.roboto-mono # the bar, kitty, dunst
          inter # rofi, the taskbar
        ];

        environment.systemPackages =
          with pkgs;
          [
            # the desktop: menus, notifications, terminal
            rofi
            dunst
            libnotify
            kitty
            polkitAgent
            networkmanagerapplet
            gsimplecal # the bar's calendar
            python3 # the keybind help and layout menu read qtile with it

            # audio, brightness
            pamixer
            pulsemixer
            pavucontrol
            brightnessctl

            # look: GTK settings, themes, cursor
            nwg-look
            adwaita-icon-theme
            loupe # image viewer
            file-roller # Thunar's archive plugin
            gnome-disk-utility # Disks: partitions, SMART, and ISO -> USB (⋮ → Restore Disk Image)
            xdg-user-dirs
          ]
          ++ orchis
          ++ [
            icons.colors
            icons.schemes
          ]
          # X11: compositor, live GTK theme changes, monitors, screenshots
          ++ lib.optionals (backend != "wayland") [
            picom
            xsettingsd
            arandr
            flameshot
            xev # randr-watch listens with it
            xrandr
            xset # the bar's Caps Lock
            xrdb # the HiDPI block in config.py
          ]
          # Wayland: screenshots, clipboard, outputs
          ++ lib.optionals wayland [
            xwayland
            grim
            slurp
            wl-clipboard
            wlr-randr
          ];
      };

    # Reaches mercury through den.batteries.host-aspects.
    homeManager =
      { lib, pkgs, ... }:
      let
        tools = lib.makeBinPath (
          with pkgs;
          [
            bash
            coreutils
            gawk
            gnugrep
            gnused
          ]
        );
      in
      {
        xdg.configFile."qtile" = {
          source = ./_config;
          recursive = true;
        };

        # The theme switcher's state: written once (Misguided), then left to
        # the switcher. `thememenu --seed` only writes files; nothing in a
        # running session is touched.
        home.activation.misguidedQtileTheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
          # first time: the whole theme; after that: repair the fixed parts
          if [ ! -f "$HOME/.local/state/misguided-qtile/current_theme" ]; then
            mode=--seed
          else
            mode=--state
          fi
          run ${pkgs.coreutils}/bin/env PATH="${tools}:$PATH" \
            "$HOME/.config/qtile/scripts/thememenu" "$mode" || true
        '';
      };
  };
}
