{ den, inputs, ... }:
{
  flake-file.inputs.chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

  den.hosts.x86_64-linux.khion = {
    users.feltfomo = { };
  };

  # keep feature selection on the aspect so the installer can list and drop it.
  den.aspects.khion = {
    includes = with den.aspects; [
      cpuid-hypervisor
      noctalia-greeter
      performance
      boot-theme
      gpu-nvidia
      astro-a50x
      networking
      tailscale
      wayland
      wooting
      tablet
      steam
      grub
      base
    ];

    nixos =
      { pkgs, ... }:
      {
        imports = [
          inputs.chaotic.nixosModules.default
          inputs.disko.nixosModules.disko
          ./_nixos/hardware.nix
          ./_nixos/disko.nix
        ];

        # four builds at once, each up to 8 of the 5700X's 16 threads: a project's gate runs its VM
        # tests side by side instead of two at a time, while one big build still gets the 8 it had.
        nix.settings = {
          max-jobs = 4;
          cores = 8;
        };

        # two light gates leave most of the 16 threads idle. a rebuild beside two of them on 2026-12-25 stalled
        # the disk 2% of the time and left 10.9 GB free, so khion runs three. lumi's four cores stay at two
        services.enishi.settings.queue.light_capacity = 3;

        # pinax sets the monitors' brightness over their cables
        hardware.i2c.enable = true;

        # khion is zen 3, so keep the cached generic clang build.
        boot.kernelPackages = pkgs.linuxPackages_cachyos;

        skadi.bootTheme.resolution = {
          width = 2560;
          height = 1440;
        };
      };
  };
}
