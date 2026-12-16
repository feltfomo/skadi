# an app whose settings must name its reactive theme gets a setup script here. the same command
# runs at activation and after each palette render, since the theme file may not exist until then.
{
  _module.args.themeSetup =
    {
      name,
      # a nushell file, or a list of them read in order, ending in the file with main.
      script,
      # what the script's main takes, from the selected package set.
      arguments ? _: [ ],
    }:
    let
      command =
        pkgs:
        let
          program = pkgs.writeText "${name}-theme-setup.nu" (
            builtins.concatStringsSep "\n" (
              map builtins.readFile ([ ./setup.nu ] ++ (if builtins.isList script then script else [ script ]))
            )
          );
        in
        "${
          pkgs.writeShellApplication {
            name = "${name}-theme-setup";
            runtimeInputs = with pkgs; [
              coreutils
              nushell
              util-linux
            ];
            text = ''
              state="''${XDG_STATE_HOME:-$HOME/.local/state}/skadi/theme-preferences"
              mkdir -p "$state"
              exec flock "$state/${name}.lock" nu --no-config-file ${program} ${pkgs.lib.escapeShellArgs (map toString (arguments pkgs))}
            '';
          }
        }/bin/${name}-theme-setup";
    in
    {
      inherit command;
      homeManager =
        { pkgs, lib, ... }:
        {
          home.activation."${name}-theme" = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            run ${command pkgs}
          '';
        };
    };
}
