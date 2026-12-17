{ lib, ... }:
# The desktop PC: Ryzen 7 5800X, RX 5700 XT, 32 GB. Everything shared lives in ../../modules; this file only
# holds what belongs to this machine. Per-machine shell settings are in home/frozen/host-settings/desktop.nix.
# Before the first build on the PC:
#   1. nixos-generate-config --show-hardware-config > hosts/desktop/hardware-configuration.nix
#   2. git add hosts/desktop/hardware-configuration.nix      (flakes only see files that git knows)
#   3. sudo nixos-rebuild switch --flake ~/nixos-config#desktop
# Modules this machine does not take (no fingerprint reader, ...) are listed in modules/default.nix (hostSkip).
{
  imports = [
    ../../modules
  ] ++ lib.optional (builtins.pathExists ./hardware-configuration.nix) ./hardware-configuration.nix;

  # Boot: make the EFI partition at least 1 GB when installing, each generation puts its kernel there
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 5;

  networking.hostName = "desktop";
  networking.networkmanager.enable = true;
  time.timeZone = "America/New_York";

  # RX 5700 XT: load the amdgpu driver in the initrd, so the screen is at full resolution from early boot
  hardware.amdgpu.initrd.enable = true;

  # Ryzen 5000: with this the CPU driver offers all three power profiles (the PERFORMANCE button in the system
  # popup). It needs CPPC switched on in the BIOS; without it the kernel quietly keeps the old driver.
  boot.kernelParams = [ "amd_pstate=active" ];

  # the NixOS release this machine was first installed with, do not raise it later
  system.stateVersion = "26.11";
}
