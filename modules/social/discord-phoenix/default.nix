{ lexicon, themeSetup, ... }:
let
  setup = themeSetup {
    name = "discord-phoenix";
    script = [
      ../../desktop/theme/design/nushell/palette.nu
      ./config/compose.nu
    ];
    arguments = pkgs: [ "${pkgs.skadi-theme-design}/share/skadi/fallback-palette.json" ];
  };
in
{
  # sunbird's installer owns phoenix in ~/.local; this gives it its libraries and the skadi theme.

  den.aspects.discord-phoenix = lexicon {
    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        programs.nix-ld.libraries =
          with pkgs;
          [
            # the gpui window and its gpu and audio backends.
            libxkbcommon
            vulkan-loader
            wayland
            libglvnd
            libgbm
            libva
            fontconfig
            freetype
            libxcb
            libpulseaudio
            # libcef, which phoenix loads for web views.
            alsa-lib
            at-spi2-atk
            at-spi2-core
            atk
            cairo
            cups
            dbus
            expat
            glib
            libx11
            libxcomposite
            libxdamage
            libxext
            libxfixes
            libxrandr
            nspr
            nss
            pango
          ]
          # libcuda and libnvcuvid for hardware video, which only the driver ships.
          ++ lib.optional (lib.elem "nvidia" config.services.xserver.videoDrivers) config.hardware.nvidia.package;
      };
    # sunbird polls the active theme file, so rewriting it is the whole reload.
    theme =
      { pkgs, ... }:
      {
        id = "discord-phoenix";
        output = ".config/discord-phoenix-theme/palette.json";
        reload = setup.command pkgs;
        template = ./config/palette.json;
        placedAs = "discord-phoenix.json";
      };
  };
}
