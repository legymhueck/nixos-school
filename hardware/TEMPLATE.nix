# TEMPLATE — copy this to hardware/pcNN.nix on the target machine and edit.
#
# This file is deliberately NOT named pcNN.nix, so flake.nix ignores it and
# no machine is accidentally configured from placeholder disks.
#
# How to produce a real one, on the machine being installed:
#
#   1. Install NixOS from the GUI ISO. IMPORTANT: in the installer, do NOT
#      tick "encrypt" — these machines hold nothing sensitive, and an
#      unencrypted setup means the disk UUIDs below are the only thing that
#      differs between machines.
#   2. Let the installer finish. It writes /etc/nixos/hardware-configuration.nix.
#   3. Copy it into this repo under the machine's label:
#
#        sudo cp /etc/nixos/hardware-configuration.nix \
#          /path/to/nixos-school/hardware/pc07.nix
#
#      The installer also writes boot.loader settings. modules/common.nix
#      already sets systemd-boot, so it is fine for both to agree, but the
#      two must not disagree on the loader.
#   4. Commit and push, then on that machine:
#
#        sudo nixos-rebuild switch --flake /etc/nixos#pc07
#
# Each machine needs its own file even though they share a model, because
# every disk has a different UUID.

{
  config, lib, pkgs, modulesPath, ... }:

  {
    imports = [
      (modulesPath + "/installer/scan/not-detected.nix")
    ];

    boot.initrd.availableKernelModules = [
      "xhci_pci"
      "ahci"
      "usbhid"
      "usb_storage"
      "sd_mod"
      "rtsx_usb_sdmmc"
    ];
    boot.initrd.kernelModules = [ ];
    boot.kernelModules = [ "kvm-intel" ];
    boot.extraModulePackages = [ ];

    # REPLACE BOTH UUIDS with the values from the target machine's
    # installer-generated hardware-configuration.nix.
    fileSystems."/" = {
      device = "/dev/disk/by-uuid/REPLACE-WITH-ROOT-UUID";
      fsType = "btrfs";
    };

    fileSystems."/home" = {
      device = "/dev/disk/by-uuid/REPLACE-WITH-ROOT-UUID";
      fsType = "btrfs";
      options = [ "subvol=home" ];
    };

    fileSystems."/nix" = {
      device = "/dev/disk/by-uuid/REPLACE-WITH-ROOT-UUID";
      fsType = "btrfs";
      options = [ "subvol=nix" ];
    };

    # The EFI System Partition. This one is a separate disk.
    fileSystems."/boot" = {
      device = "/dev/disk/by-uuid/REPLACE-WITH-ESP-UUID";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };

    swapDevices = [ ];

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  }
}
