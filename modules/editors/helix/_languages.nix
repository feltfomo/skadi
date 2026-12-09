let
  # helix merges each entry into its built-in language of the same name, so
  # only the fields that differ from the defaults are set here.
  formatOnSave = name: command: args: {
    inherit name;
    auto-format = true;
    formatter = { inherit command args; };
  };
in
{
  language = [
    ((formatOnSave "nix" "nixfmt" [ ]) // { language-servers = [ "nixd" ]; })
    (formatOnSave "lua" "stylua" [
      "--search-parent-directories"
      "--respect-ignores"
      "--stdin-filepath"
      "%{buffer_name}"
      "-"
    ])
    (
      (formatOnSave "kotlin" "ktlint" [
        "--format"
        "--stdin"
        "--log-level=none"
      ])
      // {
        language-servers = [ "kotlin-lsp" ];
      }
    )
    (
      (formatOnSave "python" "ruff" [
        "format"
        "--force-exclude"
        "--stdin-filename"
        "%{buffer_name}"
        "-"
      ])
      // {
        language-servers = [
          "pyright"
          "ruff"
        ];
      }
    )
    (formatOnSave "c" "clang-format" [
      "-assume-filename"
      "%{buffer_name}"
    ])
    (formatOnSave "toml" "taplo" [
      "format"
      "--stdin-filepath"
      "%{buffer_name}"
      "-"
    ])
    (formatOnSave "markdown" "prettier" [
      "--stdin-filepath"
      "%{buffer_name}"
    ])
    (formatOnSave "yaml" "prettier" [
      "--stdin-filepath"
      "%{buffer_name}"
    ])
  ];
}
