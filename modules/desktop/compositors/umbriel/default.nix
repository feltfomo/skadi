{
  config,
  inputs,
  lexicon,
  ...
}:
let
  lib = inputs.nixpkgs.lib;
  hosts = [
    "khion"
    "lumi"
  ];
  sharedBinds =
    pkgs: hostName:
    (inputs.lexicon.lib.toml { inherit pkgs; }).generate "umbriel-binds.toml"
      (config.skadi.bindings { inherit lib hostName; }).umbriel;
  # umbriel replaces a list set in two files rather than joining them, so each host's whole list is built here.
  autostart =
    pkgs: hostName:
    (inputs.lexicon.lib.toml { inherit pkgs; }).generate "umbriel-autostart.toml" {
      general.autostart = [
        "noctalia-session umbriel"
        # pinax reads the session's compositor variables, so it restarts with every login.
        "systemctl --user restart pinax"
        "wl-paste --type text --watch cliphist store"
        "wl-paste --type image --watch cliphist store"
      ]
      # ckb-next's daemon runs as a system service, and this client applies the keyboard's profile.
      ++ lib.optionals (hostName == "khion") [ "ckb-next --background" ];
    };
in
{
  flake-file.inputs = {
    umbriel = {
      url = "github:noctalia-dev/umbriel";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        xdg-desktop-portal-umbriel.follows = "xdg-desktop-portal-umbriel";
      };
    };
    xdg-desktop-portal-umbriel = {
      url = "github:noctalia-dev/xdg-desktop-portal-umbriel";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  den.aspects.umbriel = lexicon {
    inherit hosts;
    # the flake's module installs umbriel and its portal, registers the session for the greeter, and
    # ships umbriel-portals.conf, which sends file dialogs to luciole.
    nixos = {
      imports = [ inputs.umbriel.nixosModules.default ];
      programs.umbriel.enable = true;
    };
    furnish.directories = [
      {
        source = ./config;
        destination = ".config/umbriel";
        files = [
          {
            names = [ "outputs-khion.toml" ];
            hosts = [ "khion" ];
          }
          {
            names = [ "outputs-lumi.toml" ];
            hosts = [ "lumi" ];
          }
        ];
      }
    ];
    furnish.files = { host, pkgs, ... }: [
      {
        source = sharedBinds pkgs host.name;
        destination = ".config/umbriel/shared-binds.toml";
      }
      {
        source = autostart pkgs host.name;
        destination = ".config/umbriel/autostart.toml";
      }
    ];
    # umbriel watches its included files and reloads when one changes.
    theme = {
      id = "umbriel";
      renderers.noctalia = {
        source = ./config/colors.toml;
        output = ".config/umbriel/colors.toml";
      };
    };
  };

  # umbriel reports a bad config only as a banner at login, so each host's files are validated here
  # with the umbriel that host runs. colors.toml is a template until noctalia renders it, so it's left out.
  perSystem =
    { pkgs, system, ... }:
    {
      checks = lib.optionalAttrs (system == "x86_64-linux") (
        lib.listToAttrs (
          map (
            hostName:
            lib.nameValuePair "umbriel-config-${hostName}" (
              pkgs.runCommand "umbriel-config-${hostName}"
                {
                  nativeBuildInputs = [
                    inputs.self.nixosConfigurations.${hostName}.config.programs.umbriel.package
                  ];
                }
                ''
                  mkdir config
                  cp ${./config/config.toml} config/config.toml
                  cp ${./config}/outputs-${hostName}.toml config/
                  cp ${sharedBinds pkgs hostName} config/shared-binds.toml
                  cp ${autostart pkgs hostName} config/autostart.toml
                  umbriel config validate -c config/config.toml
                  touch $out
                ''
            )
          ) hosts
        )
      );
    };
}
