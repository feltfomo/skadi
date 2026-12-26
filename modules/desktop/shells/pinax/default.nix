{ inputs, lexicon, ... }:
{
  # the repository is private, so nix fetches it over ssh
  flake-file.inputs.pinax = {
    url = "git+ssh://git@github.com/feltfomo/pinax";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.pinax = lexicon {
    package = pkgs: inputs.pinax.packages.${pkgs.stdenv.hostPlatform.system}.default;
    homeManager =
      { config, pkgs, ... }:
      {
        # pinax fills the color templates that lexicon writes for noctalia
        xdg.configFile."pinax/templates".source =
          config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.config/noctalia";

        # a unit lets a rebuild replace the running service, which `pinax toggle` never would
        systemd.user.services.pinax = {
          Unit.Description = "Pinax desktop shell";
          Service = {
            ExecStart = "${inputs.pinax.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/pinax serve";
            # wl-copy stays in this cgroup to serve the clipboard, and has to survive a restart
            KillMode = "process";
            # a UI that stops answering ends the process with status 70, and `pinax quit` should stay quit
            Restart = "on-failure";
            RestartSec = 1;
          };
        };
      };
    theme = {
      id = "pinax";
      output = ".config/pinax/theme.toml";
      # pinax reads arx's palette tables, token for token, and polls the file, so no reload hook is needed
      template = ../../theme/arx/config/theme.toml;
    };
  };
}
