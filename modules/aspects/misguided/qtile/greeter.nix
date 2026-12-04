# misguided.greeter — LightDM with the GTK greeter: Wallpapers/twilight-cabin.png
# behind the login box, in the Misguided theme's GTK and icon themes (Orchis
# Orange, Colloid Purple) with Inter, the same as the desktop.
#
# The session list comes from qtile (see qtile.nix); "qtile" is preselected
# (services.displayManager.defaultSession).
{
  misguided.greeter.nixos =
    { pkgs, ... }:
    {
      services.xserver.displayManager.lightdm = {
        enable = true;
        background = ../../../../Wallpapers/twilight-cabin.png;

        greeters.gtk = {
          enable = true;
          theme = {
            name = "Orchis-Orange-Dark";
            package = pkgs.orchis-theme;
          };
          iconTheme = {
            name = "Colloid-Purple-Dark";
            package = pkgs.colloid-icon-theme.override { colorVariants = [ "purple" ]; };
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
