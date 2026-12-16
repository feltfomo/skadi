{
  den,
  inputs,
  lexicon,
  themeSetup,
  ...
}:
let
  setup = themeSetup {
    name = "claude-code";
    script = ./config/theme-setup.nu;
  };
  profiles = import ./_profiles.nix;
  # the profiles other than the default ~/.claude, each run through its own command.
  accounts = removeAttrs profiles [ "claude" ];
in
{
  den.aspects.claude-code.includes = [ den.aspects.claude-code-cli ];

  den.aspects.claude-code-cli = {
    includes = [ den.aspects.agents ];
  }
  // lexicon {
    package =
      pkgs:
      let
        inherit (pkgs) lib;
        claude = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
        # each account command wraps the wrapped claude, so it reads the same secrets. a binary on
        # PATH, unlike a fish function, also reaches rex-rune and every other subprocess.
        accountCommand = command: directory: ''
          makeWrapper "$out/bin/claude" "$out/bin/${command}" \
            --run ${lib.escapeShellArg ''export CLAUDE_CONFIG_DIR="''${HOME:?}/${directory}"''}
          printf '%s\n' ${lib.escapeShellArg "complete --command ${command} --wraps claude"} \
            > "$out/share/fish/vendor_completions.d/${command}.fish"
        '';
      in
      pkgs.symlinkJoin {
        name = "claude-code-${claude.version}";
        inherit (claude) pname version meta;
        paths = [ claude ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        # the github plugin reads GITHUB_PERSONAL_ACCESS_TOKEN. reading the secret at launch keeps
        # it out of other shells.
        postBuild = ''
          wrapProgram "$out/bin/claude" \
            --run 'if [ -r /run/secrets/github-token ]; then export GITHUB_PERSONAL_ACCESS_TOKEN="$(< /run/secrets/github-token)"; fi'
          mkdir -p "$out/share/fish/vendor_completions.d"
        ''
        + lib.concatStrings (lib.mapAttrsToList accountCommand accounts);
      };
    # an account links to the default profile's settings, plugins and themes, so an edit to one
    # reaches both. credentials, sessions, history and .claude.json stay its own.
    furnish.links =
      { user, ... }:
      [
        {
          source = "/home/${user.name}/${profiles.claude}";
          names = [
            "settings.json"
            "plugins"
            "themes"
          ];
          destinations = builtins.attrValues accounts;
        }
      ];
    homeManager =
      {
        config,
        pkgs,
        ...
      }:
      let
        # the keep-warm watcher runs from the skills checkout, so an edit applies without a rebuild.
        # its README covers the rest.
        keepWarm = "${config.home.homeDirectory}/Projects/skills/hooks/keep-warm.py";
      in
      {
        imports = [ setup.homeManager ];

        systemd.user.services.claude-keep-warm = {
          Unit = {
            Description = "Poke idle Claude Code agents before their prompt cache expires";
            ConditionPathExists = keepWarm;
          };
          Service = {
            Type = "oneshot";
            ExecStart = "${pkgs.python3}/bin/python3 -I ${keepWarm} watch";
          };
        };
        # a 30 second tick lands every poke within 30 seconds of the watcher's 50 minute mark.
        systemd.user.timers.claude-keep-warm = {
          Unit.Description = "Run the Claude Code keep-warm watcher every 30 seconds";
          Timer = {
            OnBootSec = "30s";
            OnUnitActiveSec = "30s";
            AccuracySec = "1s";
          };
          Install.WantedBy = [ "timers.target" ];
        };
      };
    theme =
      { pkgs, ... }:
      {
        id = "claude-code";
        output = "${profiles.claude}/themes/reactive.json";
        reload = setup.command pkgs;
        template = ./config/reactive.json;
      };
  };
}
