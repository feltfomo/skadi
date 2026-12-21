{ lib, modulesPath, ... }:
{
  # a placeholder. skadi-install overwrites this with `nixos-generate-config
  # --show-hardware-config` for the real target at install time. it's committed
  # only so `nix flake check` can evaluate nixosConfigurations.generic, and it
  # stays a minimal, plain UEFI x86_64 host. the test-only console and keyfile
  # hooks live in ./vm-test-hooks.nix, so the regenerated file stays pure.
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  boot.initrd.availableKernelModules = [
    "usb_storage"
    "xhci_pci"
    "usbhid"
    "sd_mod"
    "sr_mod"
    "nvme"
    "ahci"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
