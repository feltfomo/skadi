{
  lexicon,
  den,
  ...
}:
let
  plugins = pkgs: pkgs.callPackage ./_plugins { };
in
{
  den.aspects.nvim = {
    includes = [ den.aspects.devenv ];
  }
  // lexicon {
    package =
      pkgs:
      pkgs.symlinkJoin {
        name = "neovim-with-deps";
        nativeBuildInputs = [ pkgs.makeWrapper ];
        paths = with pkgs; [
          wl-clipboard
          tree-sitter
          ripgrep
          lazygit
          neovim
          fd
        ];
        postBuild = ''
          wrapProgram "$out/bin/nvim" \
            --set NVIM_PLUGIN_DIR "${plugins pkgs}"
        '';
      };
    furnish.directories = [
      {
        source = ./config;
        destination = ".config/nvim";
      }
    ];
    theme = {
      id = "nvim";
      output = ".config/nvim/lua/reactive/palette.lua";
      reload = ''nvim --headless -u NONE -l "$HOME/.config/nvim/reload-theme.lua"'';
      template = ./config/colors/theme-templates/palette.lua;
    };
  };

  # without this check, a spec naming a plugin Nix doesn't build fails only at startup. a parser
  # built for another nvim fails only when its first buffer opens.
  perSystem =
    { pkgs, ... }:
    {
      checks.nvim-plugins =
        pkgs.runCommand "nvim-plugins"
          {
            nativeBuildInputs = [ pkgs.neovim ];
            NVIM_PLUGIN_DIR = plugins pkgs;
          }
          ''
            export XDG_CONFIG_HOME="$TMPDIR/config" XDG_DATA_HOME="$TMPDIR/data"
            export XDG_STATE_HOME="$TMPDIR/state" XDG_CACHE_HOME="$TMPDIR/cache"
            mkdir -p "$XDG_CONFIG_HOME"
            cp -r ${./config} "$XDG_CONFIG_HOME/nvim"
            nvim --headless "+luafile ${./check-plugins.lua}"
            touch "$out"
          '';
    };
}
