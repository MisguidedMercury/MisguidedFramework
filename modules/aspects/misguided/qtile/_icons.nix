# The Colloid icon sets the themes name, as two small builds instead of one
# cross product: the plain set in four colors (Colloid-Dark, -Orange-, -Pink-,
# -Purple-Dark) and the five color schemes in their default color
# (Colloid-Catppuccin-Dark, -Dracula-, -Everforest-, -Gruvbox-, -Nord-Dark).
# Each Colloid variant is ~400 000 files; every scheme × color would be 24.
# Shared by qtile.nix and greeter.nix so both use the same build.
pkgs:
let
  colloid =
    args:
    (pkgs.colloid-icon-theme.override args).overrideAttrs {
      # an icon theme has no scripts; scanning every file for #! takes ages
      dontPatchShebangs = true;
    };
in
{
  colors = colloid {
    schemeVariants = [ "default" ];
    colorVariants = [
      "default"
      "orange"
      "pink"
      "purple"
    ];
  };
  schemes = colloid {
    schemeVariants = [
      "catppuccin"
      "dracula"
      "everforest"
      "gruvbox"
      "nord"
    ];
    colorVariants = [ "default" ];
  };
}
