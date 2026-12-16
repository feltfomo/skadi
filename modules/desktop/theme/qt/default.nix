{ lexicon, themeSetup, ... }:
let
  # publishes at activation and after each render; the kvantum theme the package ships covers the
  # time before the first.
  setup = themeSetup {
    name = "qt";
    script = import ./config/_library.nix ++ [ ./config/publish.nu ];
    arguments = pkgs: [ pkgs.skadi-qt-theme ];
  };
in
{
  skadi.packages.skadi-qt-theme = ./_package.nix;

  den.aspects.qt-hm = lexicon {
    homeManager.imports = [
      (
        {
          config,
          pkgs,
          ...
        }:
        let
          theme = pkgs.skadi-qt-theme;
          appearance = {
            color_scheme_path = "${config.xdg.configHome}/qt5ct/colors/reactive.conf";
            custom_palette = true;
            icon_theme = config.gtk.iconTheme.name;
            style = "kvantum";
          };
          fonts = {
            general = ''"Maple Mono NF,10,-1,5,50,0,0,0,0,0,0,0,0,0,0,1"'';
            fixed = ''"Maple Mono NF,10,-1,5,50,0,0,0,0,0,0,0,0,0,0,1"'';
          };
        in
        {
          imports = [ setup.homeManager ];
          home.packages = [ theme ];

          qt = {
            enable = true;
            platformTheme.name = "qtct";
            style.name = "kvantum";
            kvantum = {
              enable = true;
              settings.General.theme = "Skadi";
            };

            qt5ctSettings = {
              Appearance = appearance;
              Fonts = fonts;
            };
            qt6ctSettings = {
              Appearance = appearance // {
                color_scheme_path = "${config.xdg.configHome}/qt6ct/colors/reactive.conf";
              };
              Fonts = fonts;
            };
          };
        }
      )
    ];

    theme =
      { pkgs, ... }:
      {
        id = "qt";
        output = ".config/qt-theme/palette.json";
        reload = setup.command pkgs;
        template = ./config/reactive.json;
        placedAs = "qt.json";
      };
  };
}
