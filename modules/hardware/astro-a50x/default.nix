_: {
  # in Xbox mode the A50 X base station speaks GIP on its USB-C port, not USB
  # audio class, so snd-usb-audio never claims it. xone-wired matches every
  # Logitech 0xff/0x47/0xd0 interface and exposes the headset as an ALSA card.
  den.aspects.astro-a50x.nixos =
    { config, ... }:
    {
      # what nixpkgs' hardware.xone sets, built from a patched xone: the base
      # station reconnects whenever the headset leaves or returns, and
      # upstream's probe resets it, keeps the audio interface claimed when it
      # fails, and doesn't say which step failed. no dongle, so no dongle
      # firmware.
      boot = {
        blacklistedKernelModules = [
          "xpad"
          "mt76x2u"
        ];
        extraModulePackages = [
          (config.boot.kernelPackages.xone.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ ./xone-wired-probe.patch ];
          }))
        ];
      };
      hardware.xpad-noone.enable = true;
    };
}
