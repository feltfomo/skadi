_: {
  # in Xbox mode the A50 X base station speaks GIP on its USB-C port, not USB
  # audio class, so snd-usb-audio never claims it. xone-wired matches every
  # Logitech 0xff/0x47/0xd0 interface and exposes the headset as an ALSA card.
  den.aspects.astro-a50x.nixos =
    { config, ... }:
    {
      # the settings nixpkgs' hardware.xone makes, built from a patched xone.
      # the base station reconnects whenever the headset leaves or returns.
      # upstream's probe resets it, keeps the audio interface claimed when it
      # fails, and doesn't say which step failed. there's no dongle, so there's
      # no dongle firmware.
      boot = {
        blacklistedKernelModules = [
          "mt76x2u"
          "xpad"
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
