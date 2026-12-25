{
  inputs,
  lexicon,
  ...
}:
let
  claudeProfiles = builtins.attrValues (import ../../ai/claude-code/_profiles.nix);
in
{
  # the repository is private, so nix fetches it over ssh, at origin's main as the lock pins it
  flake-file.inputs.knack = {
    url = "git+ssh://git@github.com/feltfomo/knack";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # everything knack provides, installed from the store at the locked commit: the hooks of every
  # Claude Code session on the machine as one managed drop-in, the skills in every agent home and
  # the instructions in every Claude profile
  den.aspects.knack = {
    includes = [
      (
        { user, ... }:
        {
          nixos.programs.knack.homes.${user.userName} = {
            skills = map (profile: "${profile}/skills") claudeProfiles ++ [
              ".agents/skills"
              ".codex/skills"
            ];
            instructions = map (profile: "${profile}/CLAUDE.md") claudeProfiles;
          };
        }
      )
    ];
  }
  // lexicon {
    nixos =
      { ... }:
      {
        imports = [ inputs.knack.nixosModules.default ];
        programs.knack.enable = true;
        programs.knack.plans = "Documents/Plans";
      };
  };
}
