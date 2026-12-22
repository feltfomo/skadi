{ inputs, lexicon, ... }:
{
  # the repository is private, so nix fetches it over ssh
  flake-file.inputs.enishi = {
    url = "git+ssh://git@github.com/feltfomo/enishi";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.enishi = lexicon {
    # the daemon's default `rules.user_file`. enishi reads it through a symlink, and only the `workflow`
    # module runs it, a switch kept in enishi's store: `enishi module set workflow on`.
    furnish.files = [
      {
        source = ./rules.ron;
        destination = ".config/enishi/rules.ron";
        onConflict = "source-wins";
      }
    ];

    homeManager =
      { pkgs, ... }:
      {
        # enishi and rex come from their own aspects, so the script takes them from PATH.
        home.packages = [
          (pkgs.writeShellApplication {
            name = "team-up";
            text = builtins.readFile ./team-up.sh;
          })
        ];
      };

    nixos =
      { lib, ... }:
      {
        imports = [ inputs.enishi.nixosModules.default ];

        # an agent inherits the daemon's environment, and Claude Code reads an image paste through
        # WAYLAND_DISPLAY, so the daemon starts with the graphical session, after hyprland has given
        # systemd the display. the module's default.target start came first, and no agent could paste
        # an image.
        systemd.user.services.enishi = {
          after = [ "graphical-session.target" ];
          wantedBy = lib.mkForce [ "graphical-session.target" ];
        };

        services.enishi = {
          enable = true;
          settings = {
            # the coordinator order: the first machine leads, as go's primary did
            machines = [
              {
                name = "khion";
                ssh = "khion";
              }
              {
                name = "lumi";
                ssh = "lumi";
              }
            ];
            queue = {
              # the disk bounds this, and not the cores. at four on khion, several linkers at once filled
              # vm.dirty_bytes and everything that writes stalled 17% of the time, against 0.4% at two
              light_capacity = lib.mkDefault 2;
              aging_limit_ms = 1800000;
              default_estimate_ms = 600000;
              # a nix build's work runs in the nix daemon, outside what enishi reads of the gate, so its own
              # processes only trickle to storage. without this a long build would read stalled. devenv isn't
              # here on purpose: a gate run through it does its work in its own processes
              works_elsewhere = [ "^nix " ];
            };
            # the team check: a workspace whose orchestrators and implementers have all sat idle this long, with
            # nothing of its projects queued, fires workspace.idle, and rules.ron says who's told
            rules = {
              workspace_idle_roles = [
                "orchestrator"
                "implementer"
              ];
              workspace_idle_ms = 600000;
            };
            # each role's template is the slash command that starts it, written once, in knack's skill table.
            # the first machine holds the roles, so only khion's copy of this counts
            roles = lib.mapAttrs (_: template: { inherit template; }) inputs.knack.lib.roles;
            projects.odyssey = {
              priority = 100;
              heavy = [ "^devenv test" ];
              pins = [
                {
                  pattern = "^devenv test";
                  machine = "khion";
                }
              ];
            };
            # this repository's gates recorded `junban` before its folder was renamed
            projects.enishi = {
              formerly = [ "junban" ];
            };
          };
        };
      };
  };
}
