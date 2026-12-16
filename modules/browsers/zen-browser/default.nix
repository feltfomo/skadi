{
  lexicon,
  inputs,
  lib,
  themeSetup,
  ...
}:
let
  setup = themeSetup {
    name = "zen-browser";
    script = ./config/theme-setup.nu;
  };
  # themed websites, each with a sheet in config/sites.
  sites =
    map
      (
        site:
        site
        // {
          documents = lib.concatMapStringsSep ", " (domain: ''domain("${domain}")'') site.domains;
        }
      )
      [
        {
          name = "github";
          domains = [ "github.com" ];
        }
      ];
  siteSheetsFor =
    pkgs: args:
    pkgs.callPackage ./_site-sheets.nix (
      {
        inherit sites;
        palette = ./config/reactive-palette.css;
      }
      // args
    );

  package =
    pkgs:
    let
      twilight = inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.twilight;
      # stdin closing is the only stop signal that survives a Zen crash, since inotifywait inherits
      # Zen's ignored SIGPIPE. fd 3 belongs to Subprocess, which watches it for exit.
      paletteWatch = pkgs.writeShellApplication {
        name = "zen-palette-watch";
        runtimeInputs = with pkgs; [ inotify-tools ];
        text = ''
          exec 4<&0
          inotifywait --monitor --event close_write --event moved_to \
            --event move_self --event delete_self \
            --include '/(palette\.css)?$' "$1" 4<&- &
          watcher=$!
          {
            read -r _ <&4 || true
            kill "$watcher"
          } >/dev/null 2>&1 &
          reader=$!
          wait "$watcher" || true
          kill "$reader" 2>/dev/null || true
        '';
      };
      autoconfig = pkgs.replaceVars ./config/autoconfig.js {
        modules = pkgs.replaceVarsWith {
          src = ./config/palette-reload.sys.mjs;
          dir = "modules";
          replacements = {
            paletteWatch = pkgs.lib.getExe paletteWatch;
            siteDocuments = lib.concatMapStrings (site: ", ${site.documents}") sites;
          };
        };
      };
      # autoconfig goes into the unwrapped package because Zen's binary is a symlink there, so Gecko
      # never reads the wrapper's mozilla.cfg.
      unwrapped = twilight.unwrapped.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          libDir="$out/lib/${twilight.unwrapped.libName}"
          chmod u+w "$libDir/defaults/pref"
          install -m 444 ${./config/autoconfig-prefs.js} "$libDir/defaults/pref/skadi.js"
          install -m 444 ${autoconfig} "$libDir/skadi.cfg"
        '';
      });
    in
    import "${inputs.zen-browser}/wrap-zen.nix" pkgs.wrapFirefox unwrapped { };
in
{
  flake-file.inputs.zen-browser = {
    url = "github:0xc000022070/zen-browser-flake";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };

  # a broken skadi.cfg stops Zen at startup and a broken module silently stops reloading, so both
  # are checked here.
  perSystem =
    { pkgs, self', ... }:
    {
      checks.zen-site-sheets = siteSheetsFor pkgs { inherit (self'.packages) skadi-theme-design; };
      checks.zen-autoconfig =
        pkgs.runCommand "zen-autoconfig"
          {
            nativeBuildInputs = with pkgs; [ nodejs ];
          }
          ''
            install=$(dirname "$(readlink -f ${package pkgs}/bin/.zen-twilight-wrapped)")
            grep -qxF 'pref("general.config.filename", "skadi.cfg");' "$install/defaults/pref/skadi.js"
            cp "$install/skadi.cfg" skadi.cjs
            node --check skadi.cjs
            modules=$(sed -n 's|.*"file://\(.*\)".*|\1|p' skadi.cjs)
            node --check "$modules/palette-reload.sys.mjs"
            touch $out
          '';
    };

  den.aspects.zen-browser = lexicon {
    inherit package;
    inherit (setup) homeManager;
    theme =
      { pkgs, ... }:
      {
        id = "zen-browser";
        templates = map (template: template // { reload = setup.command pkgs; }) [
          {
            output = ".config/zen/theme/palette.css";
            template = ./config/reactive-palette.css;
          }
          {
            subId = "content";
            output = ".config/zen/theme/userContent.css";
            template = ./config/theme/userContent.css;
          }
          {
            subId = "chrome";
            output = ".config/zen/theme/userChrome.css";
            template = ./config/theme/userChrome.css;
          }
        ];
      };

    furnish.files =
      { pkgs, ... }:
      map
        (name: {
          source = ./config/theme + "/${name}.css";
          destination = ".config/zen/theme/${name}.css";
          representation = "writable";
          onConflict = "source-wins";
        })
        [
          "materials"
          "content"
          "chrome"
          "panels"
          "urlbar"
          "tabs"
        ]
      ++ [
        {
          source = "${siteSheetsFor pkgs { }}/sites.css";
          destination = ".config/zen/theme/sites.css";
        }
      ];
  };
}
