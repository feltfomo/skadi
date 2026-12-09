{ inputs, lexicon, ... }:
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

    # the keymap sits on ctrl+shift, hyprland's super layout one modifier over. a null action hands
    # a default chord back to the terminal (docs/shortcuts.md upstream).
    # rex-rune never writes this file. it rereads it on window focus only when the mtime or length
    # changed, so a writable copy gets a fresh mtime where a store symlink's stays at the epoch.
    furnish.files = [
      {
        source = ./config/shortcuts.json;
        destination = ".config/rex-rune/shortcuts.json";
        representation = "writable";
        onConflict = "source-wins";
      }
    ];

    homeManager =
      { lib, pkgs, ... }:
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
          # the server outlives a login (linger), so the display it started with goes stale when the
          # next session runs another compositor on another socket. panes get a fixed path instead,
          # which wayland-session-link points at whichever compositor is current.
          Service.Environment = [ "WAYLAND_DISPLAY=%t/wayland-session" ];
        };
        systemd.user.services.wayland-session-link = {
          Unit = {
            Description = "Point %t/wayland-session at the current compositor's socket";
            After = [ "graphical-session.target" ];
            PartOf = [ "graphical-session.target" ];
            ConditionEnvironment = "WAYLAND_DISPLAY";
          };
          Service = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${pkgs.coreutils}/bin/ln -sfn %t/\${WAYLAND_DISPLAY} %t/wayland-session";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      };
  };
}
