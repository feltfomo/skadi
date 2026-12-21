# DO-NOT-EDIT. This file was auto-generated using github:vic/flake-file.
# Use `nix run .#write-flake` to regenerate it.
{
  description = "skadi";

  outputs = inputs: import ./outputs.nix inputs;

  nixConfig = {
    extra-substituters = [
      "https://noctalia.cachix.org"
      "https://hyprland.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    arx = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/arx?ref=effort/client&rev=2af4a0391756f0d4d1ecc6fe5ceb4d842edf1a1c";
    };
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    claude-operator = {
      flake = false;
      url = "github:feltfomo/claude-operator";
    };
    ct-terminal = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/ct-terminal";
    };
    ct-terminal-recorder = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/ct-terminal?rev=8dd4002eaa5219c66affccebdaeeac195ad99b5c";
    };
    den.url = "github:denful/den/v0.20.0";
    disko = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/disko";
    };
    dms = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:AvengeMedia/DankMaterialShell";
    };
    enishi = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/enishi";
    };
    flake-file.url = "github:denful/flake-file/v0.3.0";
    flake-parts.url = "github:hercules-ci/flake-parts";
    herdr = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:herdrdev/herdr";
    };
    home-manager = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/home-manager";
    };
    hyprland.url = "github:hyprwm/Hyprland?ref=v0.57.2";
    impermanence.url = "github:nix-community/impermanence";
    import-tree.url = "github:vic/import-tree";
    knack = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/knack";
    };
    lexicon = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:feltfomo/lexicon";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    luciole = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:noctalia-dev/luciole";
    };
    mango = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:mangowm/mango";
    };
    millennium = {
      inputs = {
        millennium-src.follows = "millennium-src";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:SteamClientHomebrew/Millennium/dee8e60f689b4f42b04eea0a4f4f063ecd8609aa?dir=packages/nix";
    };
    millennium-src = {
      flake = false;
      url = "github:SteamClientHomebrew/Millennium/dee8e60f689b4f42b04eea0a4f4f063ecd8609aa";
    };
    niri = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:epireyn/niri-flake";
    };
    nixcord.url = "github:4evy/nixcord";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    no-ai-slop = {
      flake = false;
      url = "github:petergyang/no-ai-slop/000650b156983f5159695b441477f4e63b25dc85";
    };
    noctalia = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:noctalia-dev/noctalia";
    };
    noctalia-community-plugins = {
      flake = false;
      url = "github:noctalia-dev/community-plugins/7301e1aaeddf3575e8778f208ea0f41f64932046";
    };
    noctalia-greeter = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:noctalia-dev/noctalia-greeter";
    };
    noctalia-official-plugins = {
      flake = false;
      url = "github:noctalia-dev/official-plugins/8c6b90fa92519bd2da1dd8b5f2cc940cce08367f";
    };
    pi-extensions = {
      inputs = {
        home-manager.follows = "home-manager";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:feltfomo/pi-extensions";
    };
    pinax = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "git+ssh://git@github.com/feltfomo/pinax";
    };
    rex = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    };
    rex-rune.url = "github:shuv1337/rex-rune";
    rscode = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:rokartur/rscode";
    };
    sops-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:Mic92/sops-nix";
    };
    spicetify-lucid = {
      flake = false;
      url = "gitlab:sanoojes/spicetify-lucid?ref=main";
    };
    spicetify-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:Gerg-L/spicetify-nix";
    };
    treefmt-nix = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:numtide/treefmt-nix";
    };
    umbriel = {
      inputs = {
        nixpkgs.follows = "nixpkgs";
        xdg-desktop-portal-umbriel.follows = "xdg-desktop-portal-umbriel";
      };
      url = "github:noctalia-dev/umbriel";
    };
    xdg-desktop-portal-umbriel = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:noctalia-dev/xdg-desktop-portal-umbriel";
    };
    zen-browser = {
      inputs = {
        home-manager.follows = "home-manager";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:0xc000022070/zen-browser-flake";
    };
  };

}
