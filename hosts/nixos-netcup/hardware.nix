# Disk layout of the vServer. This replaces the output of
# nixos-generate-config: the file systems are looked up by label, so the same
# file works on every netcup vServer partitioned as described in the README.

{ modulesPath, ... }:

{
  imports = [
    # virtio drivers for disk, network and console
    (modulesPath + "/profiles/qemu-guest.nix")
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = "x86_64-linux";
}
