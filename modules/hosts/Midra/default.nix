# Midra (formerly Malenia) — desktop. AMD Ryzen + Intel Arc. Keeps the gaming stack.
# mango desktop, and the same dev setup as Romina; rebuilt from Romina with
# `mcli push Midra mercury@midra`.
{ misguided, ... }:
{
  den.hosts.x86_64-linux.Midra.settings.misguided.impermanence.wipeRootOnBoot = false; # MIGRATION dry run (guide, Phase B): delete to turn the wipe on

  den.hosts.x86_64-linux.Midra.settings.misguided.mango.refreshRate = 165; # the monitor's 165 Hz mode

  den.hosts.x86_64-linux.Midra.settings.misguided.disk = {
    device = "/dev/nvme0n1"; # check with `lsblk`
    # Still encrypted, but the TPM unlocks it at boot, so Midra can be rebooted
    # remotely. Romina (travels) is the only machine that asks for a passphrase.
    # Protects a pulled disk, not a stolen machine: no Secure Boot yet (see
    # tpmUnlock in aspects/misguided/disk.nix).
    # One-time, on Midra:  sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/luks
    tpmUnlock = true;
  };

  den.aspects.Midra = {
    includes = [
      misguided.desktop
      misguided.disk
      misguided.impermanence
      misguided.gaming
      misguided.ssh # key-only SSH, so Romina can `mcli push Midra mercury@midra`
      misguided.dev # Zed, Flutter, languages, containers (same as Romina)
    ];

    nixos =
      { pkgs, ... }:
      {
        imports = [
          ./_hardware-configuration.nix
          ./_intel-arc.nix
        ];

        # Arc (Battlemage) runs on the `xe` driver, which wants a recent kernel.
        boot.kernelPackages = pkgs.linuxPackages_latest;
      };
  };
}
