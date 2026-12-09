{ inputs, ... }:
{
  flake-file.inputs.luciole = {
    url = "github:noctalia-dev/luciole";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.luciole.nixos =
    { pkgs, ... }:
    let
      luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    {
      imports = [ inputs.luciole.nixosModules.default ];
      programs.luciole = {
        enable = true;
        package = luciole;
      };
      # trash and remote folders go through gvfs.
      services.gvfs.enable = true;
      # registered for every session, but only umbriel's portal config picks it for file dialogs.
      xdg.portal.extraPortals = [ luciole ];
    };
}
