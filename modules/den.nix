{
  den,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs.den.url = "github:denful/den/v0.20.0";

  imports = [ inputs.den.flakeModule ];

  # home-manager owns packages and program modules
  den.schema.user.classes = lib.mkDefault [ "homeManager" ];

  # each feature keeps its system and home parts in one aspect, so every host takes the system
  # parts of its users' aspects.
  den.schema.host.includes = [ den.batteries.user-aspects ];
  # den drops this setting on 2027-01-01; remove it then.
  den.migrations.user-host-content.acknowledged = true;

  # aspects publish the paths their state needs, and impermanence bind-mounts them.
  den.quirks.persistence.description = "Impermanence paths declared by feature aspects";

  # the shared state version stays pinned
  den.default.homeManager.home.stateVersion = "25.11";
  den.default.nixos.system.stateVersion = "25.11";
}
