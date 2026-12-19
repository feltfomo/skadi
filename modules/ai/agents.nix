{ lexicon, inputs, ... }:
let
  claudeProfiles = builtins.attrValues (import ./claude-code/_profiles.nix);
  skillDestinations = map (profile: "${profile}/skills") claudeProfiles ++ [
    ".agents/skills"
    ".codex/skills"
  ];
in
{
  # no nixpkgs follows: its packages pin native libraries, such as aws-lc for codex, to the nixpkgs
  # it builds and tests against.
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";
  # built against that same nixpkgs, so codex and the other agents download instead of compiling.
  flake-file.nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  den.aspects.agents = lexicon {
    # knack's skills and the instructions are installed by knack's own module (modules/dev/knack).
    furnish = {
      # the skill comes from the same checkout as the installed binary, so its commands match.
      directories = map (destination: {
        source = "${inputs.herdr}/skills/herdr";
        destination = "${destination}/herdr";
      }) skillDestinations;
    };
  };
}
