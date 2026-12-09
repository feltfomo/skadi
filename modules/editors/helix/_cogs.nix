{
  lib,
  stdenv,
  linkFarm,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  oniguruma,
}:
let
  # each name is the directory a `(require "<name>/...")` resolves under, and
  # matches the `package-name` in the plugin's cog.scm, which is what plugins
  # use to require each other.
  sources = lib.mapAttrs (_: fetchFromGitHub) {
    vim-hx = {
      owner = "mattwparas";
      repo = "vim.hx";
      rev = "43f9c7fd26216c15fdf2455ac19ff0441a272876";
      hash = "sha256-ITssLSJGdhwlt7JBZKFaFrxwme9HyFOY6NrGpIY+1q4=";
    };
    notify = {
      owner = "chuwy";
      repo = "notify.hx";
      rev = "0a328073e6d3e5041346374ae747c275ab8ce746";
      hash = "sha256-shKUVnJw2j0yYO+mTHsKie+d1VrJGWDTRul+PTpqlhs=";
    };
    glyph = {
      owner = "Ra77a3l3-jar";
      repo = "glyph.hx";
      rev = "c032131086358d4702ab134a5e081bcfdf7511b4";
      hash = "sha256-b4zg9bmXKfP2hRycNiYcLkkziZaQQ+kOmmntEjGEokE=";
    };
    forest = {
      owner = "Ra77a3l3-jar";
      repo = "forest.hx";
      rev = "009a8fe8e88075741d1efaab07634fa712cf6f1f";
      hash = "sha256-S2uUtZ2TZDHMZfu3CH2PAp4rfNTPNoD1RupEqFmkgaM=";
    };
    oil = {
      owner = "Ra77a3l3-jar";
      repo = "oil.hx";
      rev = "8c5b8c8f5eea4a0232a838a88fdb1a072bd8bfee";
      hash = "sha256-FaF5NHSQyPWfwvBC/LS3w2rG4fvOqaj+pL76TLXRrIw=";
    };
    flash = {
      owner = "shybovycha";
      repo = "flash.hx";
      rev = "6e4e6e1ffdb7d1f7312b9c6d0ac335cbaccfdc60";
      hash = "sha256-Z5YvcnQYkeHYYL0JVoQFsQMhBThmcxaWLKqYbUk3ATs=";
    };
    scooter = {
      owner = "thomasschafer";
      repo = "scooter.hx";
      rev = "ac8d227a7861c83629f836fde2b7c800d89862b7";
      hash = "sha256-EgPyaNGVfu3bV1VOBs2EQNwRKHsg/UDksjUro3QvEhk=";
    };
    scopeline = {
      owner = "Ra77a3l3-jar";
      repo = "scopeline.hx";
      rev = "40a5855ca2b67cd9bc8f00fc9fbf232a00a89d0c";
      hash = "sha256-ZX1y7FPBCAGCULWxHdjF5mupGg/bx7KwTNAhqYwIvUQ=";
    };
    moka = {
      owner = "Ra77a3l3-jar";
      repo = "moka.hx";
      rev = "22059191425b7dbefa44060048bede3fe8676933";
      hash = "sha256-5312U/diMFsU/XRdF91aLRPLLuK9+iEHJSJPvmsuHV4=";
    };
  };

  # steel loads a native library only if it was built against the steel-core
  # revision helix links. this scooter.hx revision pins 24cd21598c, the one in
  # steelix's Cargo.lock; bump the two together.
  scooterNative = rustPlatform.buildRustPackage {
    pname = "scooter-hx-native";
    version = "0-unstable-2026-11-30";
    src = sources.scooter;
    cargoHash = "sha256-hx8UqIvYhQcZR8CumS9nFVGC4UUDIxOWxpCRsYA4P2I=";
    cargoBuildFlags = [
      "--lib"
      "--package"
      "scooter-hx-engine"
    ];
    nativeBuildInputs = [ pkg-config ];
    buildInputs = [ oniguruma ];
    env.RUSTONIG_SYSTEM_LIBONIG = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 target/${stdenv.hostPlatform.rust.cargoShortTarget}/release/libscooter_hx${stdenv.hostPlatform.extensions.sharedLibrary} -t "$out/lib"
      runHook postInstall
    '';
  };
in
{
  searchPath = linkFarm "helix-steel-cogs" (
    lib.mapAttrsToList (name: path: { inherit name path; }) sources
  );
  # file names steel looks up in $STEEL_HOME/native, mapped to the built library.
  native = {
    "libscooter_hx${stdenv.hostPlatform.extensions.sharedLibrary}" =
      "${scooterNative}/lib/libscooter_hx${stdenv.hostPlatform.extensions.sharedLibrary}";
  };
}
