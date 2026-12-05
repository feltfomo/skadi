{ lexicon, inputs, ... }:
let
  checkoutFor = user: "/home/${user.name}/Projects/skills";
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
    furnish = {
      links =
        { user, ... }:
        [
          # every agent's instructions name these skills, so every agent home gets all of them.
          {
            source = checkoutFor user;
            names = [
              "agentic-workflow-subagent"
              "agentic-workflow-team"
              "technical-writing"
              "agentic-workflow"
              "store-delete"
              "enishi"
            ];
            destinations = skillDestinations;
          }
          {
            source = "${checkoutFor user}/instructions/AGENTS.md";
            destination = ".codex/AGENTS.md";
          }
        ]
        # the global instructions link into the checkout so edits there apply without a rebuild.
        ++ map (profile: {
          source = "${checkoutFor user}/instructions/CLAUDE.md";
          destination = "${profile}/CLAUDE.md";
        }) claudeProfiles;
      # the skill comes from the same checkout as the installed binary, so its commands match.
      directories = map (destination: {
        source = "${inputs.herdr}/skills/herdr";
        destination = "${destination}/herdr";
      }) skillDestinations;
    };
  };
}
