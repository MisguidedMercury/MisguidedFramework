# misguided.mango — the desktop (Romina, Midra): the MangoWM compositor with
# no bar, rofi menus, dunst and kitty in one "dusk" palette, adapted from
# JustAGuyLinux's mango-classic. Login screen: misguided.greeter (LightDM).
#
#   _config/                 -> ~/.config/mango (read-only, from the Nix store)
#   settings.wallpaper       -> ~/.config/mango/wallpaper/current
#   settings.refreshRate,
#   settings.extraConfig     -> ~/.config/mango/host.conf (read last)
#
# Edit the files in _config/ and rebuild, then Super+Shift+r reloads mango in
# place (exec_once lines in autostart.conf wait for the next login).
# `nix develop .#mango` has `mango -p` to check the config first.
#
# kitty's config is _config/kitty/kitty.conf: config.conf sets
# KITTY_CONFIG_DIRECTORY for everything mango starts.
{ lib, misguided, ... }:
{
  misguided.mango = {
    includes = [ misguided.greeter ];

    settings.wallpaper = lib.mkOption {
      type = lib.types.path;
      default = ../../../../Wallpapers/firewatch.jpg;
      description = ''
        The desktop's wallpaper (awww, at login) and the LightDM login
        screen's background.
      '';
    };

    settings.refreshRate = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      example = 165;
      description = ''
        Run every screen at the refresh rate closest to this, at its current
        resolution (_config/scripts/refresh-rate, at login). null leaves
        each screen at its preferred mode.
      '';
    };

    settings.extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = ''
        monitor_rule=name:^eDP-1$,scale:1.25
        env=WLR_NO_HARDWARE_CURSORS,1
      '';
      description = ''
        mango config lines for this machine only (monitors, a software
        cursor…), written to ~/.config/mango/host.conf and read after the
        shared files.
      '';
    };

    nixos =
      { pkgs, ... }:
      let
        icons = import ./_icons.nix pkgs;

        # autostart.conf starts the polkit agent by this name
        polkitAgent = pkgs.writeShellScriptBin "misguided-polkit-agent" ''
          exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1 "$@"
        '';
      in
      {
        # --- the session ---
        # mango itself, its session entry ("Mango") and the portals
        # (wlr for screen sharing and screenshots, gtk for the rest)
        programs.mango.enable = true;
        # mango-session.target: mango starts it at login, which brings up
        # graphical-session.target and the user services that wait on it
        systemd.packages = [ pkgs.mango ];

        services.xserver = {
          enable = true; # LightDM's greeter runs on X, whatever the session
          # Report 96 DPI, not the panel's physical one, so the login screen
          # matches the desktop's size.
          dpi = 96;
          xkb.layout = "us";
        };
        services.displayManager.defaultSession = "mango";
        services.libinput.enable = true;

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
        services.blueman.enable = true; # blueman-manager (no bar, so no applet)

        xdg.portal.config.common.default = [ "gtk" ];
        # programs.mango spells this interface "ScreenShot", which no portal
        # matches; the real name, so screenshots go through wlr too
        xdg.portal.config.mango."org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];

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
          NIXOS_OZONE_WL = "1"; # Electron/Chromium apps on Wayland, not XWayland
          QT_QPA_PLATFORM = "wayland;xcb";
          _JAVA_AWT_WM_NONREPARENTING = "1"; # Java GUIs under a tiling compositor
        };

        fonts.packages = with pkgs; [
          nerd-fonts.roboto-mono # kitty, dunst, the keybinding sheet
          inter # rofi
        ];

        environment.systemPackages = with pkgs; [
          # the desktop: terminal, wallpaper, menus, notifications, idle
          kitty
          awww # the wallpaper (swww's successor)
          rofi # 2.x: native Wayland
          dunst
          libnotify
          swayidle
          wlopm # screens off / on
          jq # the status popup and layout menu read `mmsg get` with it
          polkitAgent
          xwayland # X apps (Steam…)

          # screenshots, clipboard, monitors
          grim
          slurp
          wl-clipboard
          wlr-randr
          wdisplays # arrange monitors, then copy the result into extraConfig

          # audio, brightness, media keys
          pamixer
          pulsemixer
          pavucontrol
          brightnessctl
          playerctl

          # look: GTK settings, themes, cursor
          nwg-look
          orchis-theme # Orchis-Grey-Dark
          icons # Colloid-Grey-Dracula-Dark
          adwaita-icon-theme
          loupe # image viewer
          file-roller # Thunar's archive plugin
          gnome-disk-utility # Disks: partitions, SMART, and ISO -> USB (⋮ → Restore Disk Image)
          xdg-user-dirs
        ];
      };

    # Reaches mercury through den.batteries.host-aspects.
    homeManager =
      { host, ... }:
      let
        cfg = host.settings.misguided.mango;
      in
      {
        xdg.configFile."mango" = {
          source = ./_config;
          recursive = true;
        };
        xdg.configFile."mango/wallpaper/current".source = cfg.wallpaper;
        xdg.configFile."mango/host.conf".text = ''
          # host.conf — this machine's own mango lines, from its
          # settings.misguided.mango.refreshRate and .extraConfig (written by Nix).
          ${lib.optionalString (cfg.refreshRate != null) ''
            exec_once=~/.config/mango/scripts/refresh-rate ${toString cfg.refreshRate}
          ''}${cfg.extraConfig}
        '';
      };
  };
}
