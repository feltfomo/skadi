{
  lib,
  pkgs,
  modulesPath,
  ...
}:
{
  # qemu-guest pulls in the virtio stack. the vm needs none of the real hosts' nvme, nvidia or
  # ckb-next setup.
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  boot.initrd.availableKernelModules = [
    "virtio_scsi"
    "virtio_pci"
    "virtio_blk"
    "sd_mod"
    "sr_mod"
    "ahci"
  ];
  boot.kernelModules = [ ];

  # vm-test needs ttyS0 for headless boot diagnostics.
  # tty0 keeps an attached graphical console usable.
  boot.kernelParams = [
    "console=tty0"
    "console=ttyS0,115200"
  ];

  # vm-test enrolls the deterministic disko key without a trailing newline.
  # the vm-only initrd keyfile matches it for unattended boot.
  boot.initrd.systemd.contents."/luks.key".source = pkgs.writeText "vm-luks-key" "disko";
  boot.initrd.luks.devices.cryptroot.keyFile = "/luks.key";

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
