{ inputs, ... }:
{
  # superlogical's own flake: the released rex binary, patched for nixos, with its home-manager
  # module. its nixpkgs only supplies patchelf, glibc and pam, so it follows ours.
  flake-file.inputs.rex = {
    url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  # rex rune is an unofficial native client, used until the official linux client exists. no
  # nixpkgs follows: it needs a newer rust and zig than nixos-unstable may carry, and its cachix
  # cache only hits on its own pin (docs/nix.md upstream).
  flake-file.inputs.rex-rune.url = "github:shuv1337/rex-rune";

  den.aspects.rex.homeManager =
    { pkgs, ... }:
    {
      imports = [ inputs.rex.homeManagerModules.default ];

      # the rex command, its terminfo entry and the ssh guard, which works through programs.ssh.
      programs.rex.enable = true;
      # the personal server, a systemd user service that runs while feltfomo is logged in.
      services.rex.enable = true;

      home.packages = [ inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.default ];
    };
}
