{ inputs, lexicon, ... }:
{
  # the repository is private, so nix fetches it over ssh. `ct-terminal` follows master and supplies
  # the module and the discovery collector, which change often
  flake-file.inputs.ct-terminal = {
    url = "git+ssh://git@github.com/feltfomo/ct-terminal";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  # the recorder's build, pinned by rev in the url so a lock update for discovery never moves it.
  # a recorder restart drops seconds of the week's data, so it moves only when this rev is edited
  flake-file.inputs.ct-terminal-recorder = {
    url = "git+ssh://git@github.com/feltfomo/ct-terminal?rev=b5cd25d2354d65f7091ff4d03486db3aca21a7a5";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # the headless market-data recorder and its paper wallets, as user services. it records all week,
  # so it starts with default.target under lingering, not with a login. khion only: the exchange caps
  # subscriptions per address, the recorder holds most of them, and lumi goes out through the same one
  den.aspects.ct-terminal = lexicon {
    hosts = [ "khion" ];
    nixos =
      { pkgs, ... }:
      let
        system = pkgs.stdenv.hostPlatform.system;
      in
      {
        imports = [ inputs.ct-terminal.nixosModules.default ];
        services.ct-terminal = {
          enable = true;
          package = inputs.ct-terminal-recorder.packages.${system}.default;
          discovery = {
            enable = true;
            package = inputs.ct-terminal.packages.${system}.default;
          };
        };
      };
  };
}
