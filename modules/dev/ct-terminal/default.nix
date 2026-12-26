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
    url = "git+ssh://git@github.com/feltfomo/ct-terminal?rev=a33c2ea74427bb3149ee7821d6f1391e0678dbc1";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # the headless market-data recorder and its paper wallets, as user services. it records all week,
  # so it starts with default.target under lingering, not with a login. khion only: the exchange caps
  # subscriptions per address, the recorder holds most of them, and lumi goes out through the same one
  den.aspects.ct-terminal = lexicon {
    hosts = [ "khion" ];
    nixos =
      { config, pkgs, ... }:
      let
        system = pkgs.stdenv.hostPlatform.system;
        predictKey = "predict-fun-api-key";
      in
      {
        imports = [ inputs.ct-terminal.nixosModules.default ];
        # predict.fun's data key reads market data and can't trade, since orders there also need a
        # wallet's signature. owned by feltfomo because the scanner is a user service
        sops.secrets.${predictKey} = {
          owner = "feltfomo";
          mode = "0400";
        };
        skadi.provision.secrets.${predictKey} = {
          method = "paste";
          prompt = "predict.fun read-only API key (developers.predict.fun, app tokens)";
        };
        # the desktop app, a viewer over the recorder's files
        environment.systemPackages = [ inputs.ct-terminal.packages.${system}.gui ];
        services.ct-terminal = {
          enable = true;
          # every user manager on the host gets the user units; only this one runs them
          user = "feltfomo";
          package = inputs.ct-terminal-recorder.packages.${system}.default;
          discovery = {
            enable = true;
            package = inputs.ct-terminal.packages.${system}.default;
          };
          # the scanner follows master with discovery, so its changes never move the pinned recorder
          prediction = {
            enable = true;
            package = inputs.ct-terminal.packages.${system}.default;
            predictKeyFile = config.sops.secrets.${predictKey}.path;
            # the default 20 GB holds about six days. the books grow about 3 GB a day, and the
            # analysis reads them from the scanner's first day
            budgetGb = 100;
          };
        };
      };
  };
}
