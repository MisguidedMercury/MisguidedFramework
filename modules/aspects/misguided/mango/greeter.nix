# misguided.greeter — LightDM with the GTK greeter: the desktop's wallpaper
# (settings.misguided.mango.wallpaper, Wallpapers/firewatch.jpg by default)
# behind the login box, in the desktop's GTK and icon themes (Orchis Grey,
# Colloid Grey Dracula) with Inter.
#
# The session comes from mango (programs.mango); "mango" is preselected
# (services.displayManager.defaultSession in mango.nix).
{
  misguided.greeter.nixos =
    { host, pkgs, ... }:
    {
      services.xserver.displayManager.lightdm = {
        enable = true;
        background = host.settings.misguided.mango.wallpaper;

        greeters.gtk = {
          enable = true;
          theme = {
            name = "Orchis-Grey-Dark";
            package = pkgs.orchis-theme;
          };
          iconTheme = {
            name = "Colloid-Grey-Dracula-Dark";
            package = import ./_icons.nix pkgs; # the desktop's build
          };
          cursorTheme = {
            name = "Adwaita";
            package = pkgs.adwaita-icon-theme;
            size = 24;
          };
          clock-format = "%a %d %b  %I:%M %p";
          indicators = [
            "~host"
            "~spacer"
            "~clock"
            "~spacer"
            "~session"
            "~a11y"
            "~power"
          ];
          extraConfig = ''
            font-name = Inter 11
            xft-antialias = true
            xft-hintstyle = hintslight
            xft-rgba = rgb
            # the wallpaper for everyone, not each user's own
            user-background = false
            position = 50%,center 50%,center
            screensaver-timeout = 60
          '';
        };
      };
    };
}
