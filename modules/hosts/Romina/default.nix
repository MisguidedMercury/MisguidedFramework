# Romina (formerly Radahn) — dev laptop and the source of the lab.
# Intel Core i7-11500H (Iris Xe) + NVIDIA RTX 3050 Ti (PRIME offload).
# The rest of the lab is built and pushed from here:
#   mcli switch                          this machine
#   mcli deploy Malenia root@<pi-ip>     first install of the Pi (nixos-anywhere)
#   mcli push Metyr mercury@Metyr        update a server over SSH
{ misguided, ... }:
{
  den.hosts.x86_64-linux.Romina.settings.misguided = {
    mango.refreshRate = 120; # the panel's 120 Hz mode
    disk = {
      device = "/dev/nvme0n1"; # check with `lsblk`
      swapSize = "16G";
      # Travels, so it keeps the LUKS passphrase at boot (no tpmUnlock).
    };
    # MIGRATION: dry run — /persist bind mounts on, nothing wiped. Copy state
    # first (guide, Phase B), then delete this line to turn the wipe on.
    impermanence.wipeRootOnBoot = false;
  };

  den.aspects.Romina = {
    includes = [
      misguided.desktop
      misguided.disk
      misguided.impermanence
      misguided.dev # Zed, Flutter, languages, containers (same as Midra)
    ];

    nixos = {
      imports = [
        ./_hardware-configuration.nix
        ./_nvidia.nix
      ];

      # Build Malenia (aarch64 Raspberry Pi) here under emulation.
      boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

      # Intel thermal daemon: keeps Tiger Lake CPUs from throttling hard.
      services.thermald.enable = true;
    };
  };
}
