{ lexicon, inputs, ... }:
{
  flake-file.inputs.rscode = {
    url = "github:rokartur/rscode";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.rscode = lexicon {
    package = pkgs: inputs.rscode.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };
}
