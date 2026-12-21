{
  lib,
  modulesPath,
  ...
}:
{
  # auto-detected hardware modules
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  # hardware-specific kernel modules and platform
  boot.initrd.availableKernelModules = [
    "usb_storage"
    "xhci_pci"
    "usbhid"
    "sd_mod"
    "nvme"
    "ahci"
  ];
  boot.kernelModules = [ "kvm-amd" ];
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.ckb-next.enable = true;
}
