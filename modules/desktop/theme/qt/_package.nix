{
  lib,
  stdenvNoCC,
  nushell,
  writeText,
  skadi-theme-design,
}:
let
  build = writeText "skadi-qt-theme-build.nu" (
    builtins.concatStringsSep "\n" (
      map builtins.readFile (
        [ ../setup/setup.nu ] ++ import ./config/_library.nix ++ [ ./config/build.nu ]
      )
    )
  );
in
stdenvNoCC.mkDerivation {
  pname = "skadi-qt-theme";
  version = "1.0.0";
  src = ./config;
  nativeBuildInputs = [ nushell ];
  dontBuild = true;

  installPhase = ''
    set -euo pipefail
    runHook preInstall
    library="$out/lib/skadi-qt-theme"
    mkdir -p "$library"
    cp Skadi.kvconfig "$library/"
    cp ${skadi-theme-design}/share/skadi/fallback-palette.json "$library/fallback.json"
    nu --no-config-file ${build} "$library/Skadi.kvconfig" "$library/fallback.json" "$out/share/Kvantum/Skadi"
    runHook postInstall
  '';

  meta = {
    description = "Custom wallpaper-reactive Skadi theme for Qt Widgets";
    platforms = lib.platforms.linux;
  };
}
