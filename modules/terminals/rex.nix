{ inputs, lexicon, ... }:
let
  inherit (inputs.nixpkgs.lib) attrValues mapAttrsToList range;

  # ctrl+shift mirrors the hyprland layout one modifier over: super+hjkl focuses windows and
  # super+1-9 picks workspaces, so ctrl+shift+hjkl focuses panes and ctrl+1-9 picks tabs.
  paneDirections = {
    h = "left";
    j = "down";
    k = "up";
    l = "right";
  };

  # entries follow rex-rune's shortcuts.json (docs/shortcuts.md upstream). keys a later entry
  # rebinds or nulls replace the built-in default, and null hands the chord back to the terminal.
  shortcuts = [
    {
      keys = "ctrl+shift+s";
      action = "pane.split";
      args.direction = "down";
    }
    {
      keys = "ctrl+shift+z";
      action = "pane.zoom";
    }
    # rex-rune matches a shifted character by its unshifted key, like its own cmd+shift+[ default.
    {
      keys = "ctrl+shift+[";
      action = "client.tab.previous";
    }
    {
      keys = "ctrl+shift+]";
      action = "client.tab.next";
    }
  ]
  ++ mapAttrsToList (key: direction: {
    keys = "ctrl+shift+${key}";
    action = "pane.focus";
    args = { inherit direction; };
  }) paneDirections
  ++ map (index: {
    keys = "ctrl+${toString index}";
    action = "client.tab.goto";
    args = { inherit index; };
  }) (range 1 9)
  # the alt defaults these replace: split down and the arrow pane focus.
  ++ map (keys: {
    inherit keys;
    action = null;
  }) ([ "ctrl+alt+d" ] ++ map (direction: "ctrl+alt+${direction}") (attrValues paneDirections));
in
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

  den.aspects.rex = lexicon {
    package = pkgs: inputs.rex-rune.packages.${pkgs.stdenv.hostPlatform.system}.default;

    # rex-rune never writes this file. it rereads it on window focus only when the mtime or length
    # changed, so a writable copy gets a fresh mtime where a store symlink's stays at the epoch.
    furnish.files = [
      {
        source = builtins.toFile "rex-rune-shortcuts.json" (builtins.toJSON { inherit shortcuts; });
        destination = ".config/rex-rune/shortcuts.json";
        representation = "writable";
        onConflict = "source-wins";
      }
    ];

    homeManager =
      { lib, ... }:
      {
        imports = [ inputs.rex.homeManagerModules.default ];

        # the rex command, its terminfo entry and the ssh guard, which works through programs.ssh.
        programs.rex.enable = true;
        # the personal server, a systemd user service that runs while feltfomo is logged in.
        services.rex.enable = true;
        # a pane inherits the server's environment, so the server starts with the graphical session,
        # after hyprland has given systemd WAYLAND_DISPLAY. the module's default.target start came
        # first, and nothing launched from a pane could open a window.
        systemd.user.services.rex = {
          Unit.After = [ "graphical-session.target" ];
          Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
        };
      };
  };
}
