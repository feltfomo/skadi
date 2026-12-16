{ lexicon, themeSetup, ... }:
let
  setup = themeSetup {
    name = "equibop";
    script = ./config/theme-setup.nu;
  };
in
{
  den.aspects.equibop = lexicon {
    package = pkgs: pkgs.equibop;
    inherit (setup) homeManager;
    theme =
      { pkgs, ... }:
      {
        id = "equibop";
        output = ".config/equibop/themes/reactive.theme.css";
        reload = setup.command pkgs;
        template = ./config/reactive.css;
        transform = palette: pkgs.callPackage ./config/_system24.nix { inherit palette; };
      };
  };
}
