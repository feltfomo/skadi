{ lexicon, themeSetup, ... }:
let
  setup = themeSetup {
    name = "gtk";
    script = ./config/theme-setup.nu;
    arguments = pkgs: [ pkgs.skadi-gtk-theme ];
  };
in
{
  skadi.packages.skadi-gtk-theme = ./_package.nix;

  den.aspects.gtk-theme = lexicon {
    inherit (setup) homeManager;
    theme =
      { pkgs, ... }:
      {
        id = "gtk";
        templates = [
          {
            subId = "gtk3";
            output = ".config/gtk-3.0/reactive.css";
            placedAs = "gtk3.css";
            template = ./config/reactive-gtk3.css;
          }
          {
            subId = "gtk4";
            output = ".config/gtk-4.0/reactive.css";
            reload = setup.command pkgs;
            placedAs = "gtk4.css";
            template = ./config/reactive-gtk4.css;
          }
        ];
      };
  };
}
