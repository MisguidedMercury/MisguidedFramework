# misguided.desktop — the shared graphical desktop (Romina, Midra): qtile
# with the LightDM login screen, audio, printing, fonts and the everyday GUI apps
# (was hosts/common/desktop.nix + modules/home/desktop.nix). The window
# manager, its tools and the login screen live in qtile/ (misguided.qtile,
# misguided.greeter).
{ inputs, misguided, ... }:
{
  # Sidra — Apple Music desktop client. Not in nixpkgs. Left on its own
  # nixpkgs: it builds on CastLabs Electron (Widevine DRM).
  flake-file.inputs.sidra.url = "github:wimpysworld/sidra";

  misguided.desktop = {
    includes = [
      misguided.base
      misguided.qtile
    ];

    persist.directories = [
      "/var/lib/bluetooth" # paired devices
      "/var/lib/cups" # printers
      "/var/lib/AccountsService" # user picture and session choice
      "/var/lib/colord"
      "/var/lib/upower"
    ];

    nixos =
      { lib, pkgs, ... }:
      let
        # TEMPORARY — Discord 1.0.170+ crashes at start on NixOS with "Cannot
        # find module 'discord_desktop_core'": the new updater only loads
        # modules from build_info.json's `localModulesRoot`, which nixpkgs
        # doesn't set yet (NixOS/nixpkgs#587050, fix in #596428). Set it to
        # the package's own modules (and keep the updater off), as reported
        # working in that issue. Applies only to the affected versions; delete
        # this block once the nixpkgs fix is in your lock.
        discord =
          if pkgs.discord ? unwrappedDiscord && lib.versionAtLeast pkgs.discord.version "1.0.170" then
            pkgs.discord.override {
              unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
                nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
                postInstall = (old.postInstall or "") + ''
                  for app in $out/opt/*/; do
                    info="''${app}resources/build_info.json"
                    [ -f "$info" ] || continue
                    jq --arg root "''${app}modules" \
                      '. + { disableUpdater: true, localModulesRoot: $root }' \
                      "$info" > build_info.json.patched
                    install -m444 build_info.json.patched "$info"
                  done
                '';
              });
            }
          else
            pkgs.discord;
      in
      {
        # Audio / Printing
        services.printing.enable = true;
        services.pulseaudio.enable = false;
        security.rtkit.enable = true;
        services.pipewire = {
          enable = true;
          alsa.enable = true;
          alsa.support32Bit = true;
          pulse.enable = true;
        };

        # System font stack. NixOS ships almost no fonts by default, so GTK apps
        # fall back to ugly bitmap fonts without this. Latin, CJK, emoji, monospace.
        fonts = {
          enableDefaultPackages = true;
          packages = with pkgs; [
            noto-fonts
            noto-fonts-cjk-sans
            noto-fonts-color-emoji
            liberation_ttf
            dejavu_fonts
            jetbrains-mono
            nerd-fonts.jetbrains-mono
            fira-code
            fira-code-symbols
            font-awesome
          ];
          fontconfig.defaultFonts = {
            serif = [
              "Noto Serif"
              "Liberation Serif"
            ];
            sansSerif = [
              "Noto Sans"
              "Liberation Sans"
            ];
            monospace = [
              "JetBrains Mono"
              "DejaVu Sans Mono"
            ];
            emoji = [ "Noto Color Emoji" ];
          };
        };

        programs.firefox.enable = true;

        environment.systemPackages = [
          pkgs.unrar
          discord
          pkgs.fragments # torrents — Preferences → connect to metyr:9091 (over Tailscale)
          inputs.sidra.packages.${pkgs.stdenv.hostPlatform.system}.default # Apple Music
        ];
      };

    # Reaches mercury through den.batteries.host-aspects.
    # Wallpapers/ in the repo -> ~/Pictures/Wallpapers (read-only, from the Nix store).
    # New images must be `git add`ed before a rebuild picks them up.
    homeManager.home.file."Pictures/Wallpapers".source = ../../../Wallpapers;
  };
}
