{ lexicon, themeSetup, ... }:
let
  setup = themeSetup {
    name = "obs";
    script = ./config/theme-setup.nu;
  };
in
{
  den.aspects.obs = lexicon {
    hosts = [ "khion" ];
    nixos =
      { pkgs, ... }:
      {
        programs.obs-studio = {
          enable = true;
          plugins = with pkgs.obs-studio-plugins; [ obs-pipewire-audio-capture ];
        };
      };
    inherit (setup) homeManager;
    theme =
      { pkgs, ... }:
      {
        id = "obs";
        output = ".config/obs-studio/themes/Reactive.ovt";
        reload = setup.command pkgs;
        template = ./config/reactive.ovt;
      };
  };
}
