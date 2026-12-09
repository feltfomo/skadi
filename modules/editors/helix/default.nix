{
  inputs,
  lexicon,
  den,
  lib,
  ...
}:
let
  cogs = pkgs: pkgs.callPackage ./_cogs.nix { };
  # helix writes its generated steel modules here on every start, so it stays
  # a writable directory in home. steel reads native libraries only from its
  # native/ subdirectory, which furnish fills.
  steelHome = ".local/share/steel";
in
{
  # steelix is helix's steel plugin branch, packaged by nixpkgs until it merges.
  den.aspects.helix = {
    includes = [ den.aspects.devenv ];
  }
  // lexicon {
    package =
      pkgs:
      pkgs.symlinkJoin {
        name = "steelix-with-deps";
        nativeBuildInputs = [ pkgs.makeWrapper ];
        paths = with pkgs; [
          wl-clipboard
          steelix
        ];
        postBuild = ''
          wrapProgram "$out/bin/hx" \
            --set STEEL_SEARCH_PATHS "${(cogs pkgs).searchPath}" \
            --run 'export STEEL_HOME="''${STEEL_HOME:-$HOME/${steelHome}}"'
        '';
      };
    furnish.files =
      { pkgs, ... }:
      let
        toml = inputs.lexicon.lib.toml { inherit pkgs; };
      in
      lib.mapAttrsToList (name: source: {
        inherit source;
        destination = "${steelHome}/native/${name}";
      }) (cogs pkgs).native
      ++ [
        {
          source = toml.generate "helix-config.toml" (import ./_settings.nix);
          destination = ".config/helix/config.toml";
        }
        {
          source = toml.generate "helix-languages.toml" (import ./_languages.nix);
          destination = ".config/helix/languages.toml";
        }
      ];
    furnish.directories = [
      {
        source = ./config;
        destination = ".config/helix";
      }
    ];
    theme =
      { pkgs, ... }:
      let
        toml = inputs.lexicon.lib.toml { inherit pkgs; };
        theme = import ./_theme.nix;
        palette = import ./_palettes.nix;
      in
      {
        id = "helix";
        output = ".config/helix/themes/reactive.toml";
        template = toml.render (theme palette);
        placedAs = "reactive.toml";
      };
  };
}
