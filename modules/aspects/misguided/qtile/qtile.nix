# misguided.qtile — the qtile desktop (Romina, Midra), adapted from
# JustAGuyLinux's qtile setup: a top bar, rofi menus, dunst, Foot and a
# theme switcher (Super + Shift + t) whose default theme is GitHub Dark, over
# Wallpapers/firewatch.jpg. Login screen: misguided.greeter (LightDM, with that
# wallpaper).
#
#   _config/            -> ~/.config/qtile (read-only, from the Nix store)
#   _config/foot/foot.ini -> ~/.config/foot/foot.ini
#   ~/.local/state/misguided-qtile/   what the theme switcher writes
#
# Edit the files in _config/ and rebuild; `nix develop .#qtile` has
# `qtile check`, and `qtile start -b wayland` opens a nested session in a
# window for trying changes first.
#
# Backend: Wayland. `settings.misguided.qtile.backend` on a host picks
# "wayland" (default), "x11" or "both"; that decides the sessions LightDM
# offers ("Qtile (Wayland)" / "Qtile (X11)") and the tools installed. The
# config branches on the backend (config.py's WAYLAND): picom, xsettingsd,
# randr-watch and the X tray are X11-only, and Foot is Wayland-only (X11
# falls back to xterm).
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
      default = "wayland";
      description = ''
        Which qtile backend(s) this host is set up for: X11, Wayland, or both.
      '';
    };

    nixos =
      { host, pkgs, ... }:
      let
        backend = host.settings.misguided.qtile.backend;
        wayland = backend != "x11";
        x11 = backend != "wayland";

        qtile = pkgs.python3Packages.qtile; # psutil, dbus-fast and wlroots come with it

        # LightDM's session list. qtile ships two identical "Qtile" entries
        # (X11 and Wayland, same name), so these replace them: named, and
        # with the backend spelled out.
        session =
          kind: name: backendName:
          (pkgs.writeTextDir "share/${kind}/qtile-${backendName}.desktop" ''
            [Desktop Entry]
            Name=${name}
            Comment=Qtile on ${backendName}
            Exec=${qtile}/bin/qtile start -b ${backendName}
            Type=Application
            DesktopNames=qtile
          '').overrideAttrs
            { passthru.providedSessions = [ "qtile-${backendName}" ]; };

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
          # Report 96 DPI, not the panel's physical one, so the login screen
          # (and X11 sessions) match Firefox's size. config.py's XFT_DPI is
          # the X11 session's half of this.
          dpi = 96;
          xkb.layout = "us";
        };
        services.displayManager = {
          sessionPackages =
            lib.optional wayland (session "wayland-sessions" "Qtile (Wayland)" "wayland")
            ++ lib.optional x11 (session "xsessions" "Qtile (X11)" "x11");
          defaultSession = if wayland then "qtile-wayland" else "qtile-x11";
        };
        services.libinput.enable = true; # touchpads under X11 (Wayland: config.py's wl_input_rules)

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
          # screen sharing and screenshots under Wayland go through wlroots'
          # portal (XDG_CURRENT_DESKTOP=qtile, from the session's DesktopNames)
          config.qtile = lib.mkIf wayland {
            default = [ "gtk" ];
            "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
            "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
          };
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
        }
        // lib.optionalAttrs wayland {
          NIXOS_OZONE_WL = "1"; # Electron/Chromium apps on Wayland, not XWayland
          QT_QPA_PLATFORM = "wayland;xcb";
          _JAVA_AWT_WM_NONREPARENTING = "1"; # Java GUIs under a tiling compositor
        };

        fonts.packages = with pkgs; [
          nerd-fonts.roboto-mono # the bar, Foot, dunst
          inter # rofi, the taskbar
        ];

        environment.systemPackages =
          with pkgs;
          [
            # the desktop: qtile, menus, notifications
            qtile
            rofi # 2.x: native Wayland
            dunst
            libnotify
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
          ++ lib.optionals x11 [
            xterm # the X11 session's terminal (Foot is Wayland-only)
            picom
            xsettingsd
            arandr
            flameshot
            xev # randr-watch listens with it
            xrandr
            xset # the bar's Caps Lock
            xrdb # the HiDPI block in config.py
          ]
          # Wayland: terminal, X apps (Steam…), screenshots, clipboard, monitors
          ++ lib.optionals wayland [
            foot
            xwayland
            grim
            slurp
            wl-clipboard
            wlr-randr
            wdisplays # arrange monitors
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
        xdg.configFile."foot/foot.ini".source = ./_config/foot/foot.ini;

        # The theme switcher's state: written once (GitHub Dark), then left
        # to the switcher. `thememenu --seed` only writes files; nothing in a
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
