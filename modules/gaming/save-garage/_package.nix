{
  copyDesktopItems,
  curl,
  fetchurl,
  lib,
  makeBinaryWrapper,
  makeDesktopItem,
  patchelf,
  stdenv,
}:
# the official build, since a source build has no relay token and so no 3d models or backup service.
stdenv.mkDerivation (finalAttrs: {
  pname = "save-garage";
  version = "1.66.0";

  src = fetchurl {
    url = "https://github.com/NotHGM/save-garage/releases/download/v${finalAttrs.version}/SaveGarage-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-tJNk2yjorxlkJBxFRupx0zli8J5nTbEHBiAISttx9QQ=";
  };

  icon = fetchurl {
    url = "https://raw.githubusercontent.com/NotHGM/save-garage/v${finalAttrs.version}/assets/icon-256.png";
    hash = "sha256-0z6unExfo+jYhnGvNKj/BfH1ZUlSLC+GgKS8OLuLnWY=";
  };

  nativeBuildInputs = [
    makeBinaryWrapper
    copyDesktopItems
    patchelf
  ];

  dontConfigure = true;
  dontBuild = true;
  # fixup would strip or rewrite the python archive and the libraries the release bundles.
  dontFixup = true;

  desktopItems = [
    (makeDesktopItem {
      name = "save-garage";
      desktopName = "Save Garage";
      comment = "Edit GTA VI story saves";
      exec = "save-garage";
      icon = "save-garage";
      categories = [
        "Utility"
        "Game"
      ];
    })
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/opt"
    cp -r . "$out/opt/SaveGarage"
    # the launcher links zlib, and only sets a library path for the process it starts.
    patchelf --set-interpreter "$(cat "$NIX_CC/nix-support/dynamic-linker")" \
      --set-rpath "$out/opt/SaveGarage/_internal" \
      "$out/opt/SaveGarage/SaveGarage"
    makeBinaryWrapper "$out/opt/SaveGarage/SaveGarage" "$out/bin/save-garage" \
      --prefix PATH : ${lib.makeBinPath [ curl ]}
    install -Dm444 "$icon" "$out/share/icons/hicolor/256x256/apps/save-garage.png"

    runHook postInstall
  '';

  meta = {
    description = "Save editor for GTA VI story mode";
    homepage = "https://savegarage.dev";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "save-garage";
  };
})
