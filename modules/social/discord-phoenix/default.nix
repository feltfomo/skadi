{
  inputs,
  lexicon,
  themeSetup,
  ...
}:
let
  setup = themeSetup {
    name = "discord-phoenix";
    script = [
      ../../desktop/theme/design/nushell/palette.nu
      ./config/compose.nu
    ];
    arguments = pkgs: [ "${pkgs.skadi-theme-design}/share/skadi/fallback-palette.json" ];
  };
in
{
  flake-file.inputs.nixcord.url = "github:4evy/nixcord";

  # discord phoenix with sunbird, built and pinned by nixcord, and the skadi theme sunbird reads.
  # plugins stay managed in sunbird's settings, since nixcord writes them only when they're set here.
  den.aspects.discord-phoenix = lexicon {
    homeManager =
      { config, ... }:
      {
        imports = [ inputs.nixcord.homeModules.nixcord ];
        programs.nixcord = {
          enable = true;
          discord.phoenix = {
            enable = true;
            clientMod = "sunbird";
          };
        };
        # nixcord's sunbird can't write its own autostart entry, so the login start comes from here.
        xdg.configFile."autostart/com.discord.libdiscord.desktop".source =
          "${config.programs.nixcord.finalPackage.phoenix}/share/applications/com.discord.libdiscord.desktop";
      };
    # sunbird polls the active theme file, so rewriting it is the whole reload.
    theme =
      { pkgs, ... }:
      {
        id = "discord-phoenix";
        output = ".config/discord-phoenix-theme/palette.json";
        reload = setup.command pkgs;
        template = ./config/palette.json;
        placedAs = "discord-phoenix.json";
      };
  };
}
