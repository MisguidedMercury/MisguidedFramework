# The Colloid icon set the dusk palette uses, Colloid-Grey-Dracula-Dark
# (_config/scripts/gtk-theme, the login screen): one scheme in one color.
# Each Colloid variant is ~400 000 files, so only that one is built.
# Shared by mango.nix and greeter.nix so both use the same build.
pkgs:
(pkgs.colloid-icon-theme.override {
  schemeVariants = [ "dracula" ];
  colorVariants = [ "grey" ];
}).overrideAttrs
  {
    # an icon theme has no scripts; scanning every file for #! takes ages
    dontPatchShebangs = true;
  }
