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
        # it out of other shells. NO_FLICKER keeps fullscreen on, which the `tui` setting alone doesn't.
        postBuild = ''
          wrapProgram "$out/bin/claude" \
            --set-default CLAUDE_CODE_NO_FLICKER 1 \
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
    # the keep-warm watcher is knack's, run from the store by knack's module (modules/dev/knack).
    homeManager = {
      imports = [ setup.homeManager ];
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
