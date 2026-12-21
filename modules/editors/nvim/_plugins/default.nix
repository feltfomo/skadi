{
  lib,
  linkFarm,
  symlinkJoin,
  vimPlugins,
  vimUtils,
  fetchFromGitHub,
}:
let
  # the plugins the Lua specs use, by lazy.nvim's name for each. that name is the repository's
  # basename, and nixpkgs spells its `.` as `-` in the attribute name.
  names = [
    "nvim-treesitter-textobjects"
    "tiny-inline-diagnostic.nvim"
    "nvim-treesitter-context"
    "rainbow-delimiters.nvim"
    "nvim-dap-virtual-text"
    "render-markdown.nvim"
    "todo-comments.nvim"
    "friendly-snippets"
    "persistence.nvim"
    "SchemaStore.nvim"
    "bufferline.nvim"
    "nvim-scrollview"
    "nvim-treesitter"
    "nvim-autopairs"
    "nvim-lspconfig"
    "telescope.nvim"
    "which-key.nvim"
    "diffview.nvim"
    "gitsigns.nvim"
    "grug-far.nvim"
    "mini.surround"
    "neo-tree.nvim"
    "overseer.nvim"
    "conform.nvim"
    "dropbar.nvim"
    "lazydev.nvim"
    "lualine.nvim"
    "plenary.nvim"
    "quicker.nvim"
    "rustaceanvim"
    "trouble.nvim"
    "gradle.nvim"
    "kotlin.nvim"
    "nvim-dap-ui"
    "snacks.nvim"
    "flash.nvim"
    "mini.icons"
    "noice.nvim"
    "nvim-jdtls"
    "blink.cmp"
    "lazy.nvim"
    "mini.hues"
    "nvim-lint"
    "nui.nvim"
    "nvim-dap"
    "nvim-nio"
    "oil.nvim"
  ];

  parsers = [
    "markdown_inline"
    "markdown"
    "kotlin"
    "luadoc"
    "python"
    "vimdoc"
    "query"
    "bash"
    "diff"
    "java"
    "json"
    "rust"
    "toml"
    "yaml"
    "cpp"
    "lua"
    "nix"
    "vim"
    "nu"
    "c"
  ];

  # nixpkgs packages each grammar and its queries as separate plugins. lazy.nvim resets the
  # runtimepath to the plugins it loads, so the grammars join nvim-treesitter's directory.
  treesitter = symlinkJoin {
    name = "nvim-treesitter-with-parsers";
    paths =
      let
        withParsers = vimPlugins.nvim-treesitter.withPlugins (p: map (name: p.${name}) parsers);
      in
      [ withParsers ] ++ withParsers.dependencies;
  };

  overrides = {
    "nvim-treesitter" = treesitter;

    "neo-tree.nvim" = vimPlugins.neo-tree-nvim.overrideAttrs (old: {
      # keeps loaded sibling directories when neo-tree groups a chain of empty directories.
      patches = (old.patches or [ ]) ++ [ ./neo-tree-preserve-grouped-siblings.patch ];
    });

    # not in nixpkgs.
    "gradle.nvim" = vimUtils.buildVimPlugin {
      pname = "gradle.nvim";
      version = "0-unstable-cba2bac";
      src = fetchFromGitHub {
        owner = "oclay1st";
        repo = "gradle.nvim";
        rev = "cba2bac6b37dbc05785e8c625548fc0025564e66";
        hash = "sha256-NN/6Nxz+kKyQk3uSkwKF6cMLCsrCr13tXvKNVbp4K8k=";
      };
      dependencies = [ vimPlugins.nui-nvim ];
    };

    "kotlin.nvim" = vimUtils.buildVimPlugin {
      pname = "kotlin.nvim";
      version = "0-unstable-bc8ed55";
      src = fetchFromGitHub {
        owner = "AlexandrosAlexiou";
        repo = "kotlin.nvim";
        rev = "bc8ed5523db7e0ec2c00e26a17858e4c54d86072";
        hash = "sha256-zQseFftmVSDV7S9YnF/eNutK4vhB91IuR9ycJBxwh6g=";
      };
      dependencies = with vimPlugins; [
        trouble-nvim
        oil-nvim
        nvim-dap
      ];
    };
  };
in
linkFarm "nvim-plugins" (
  map (name: {
    inherit name;
    path = overrides.${name} or vimPlugins.${lib.replaceStrings [ "." ] [ "-" ] name};
  }) names
)
