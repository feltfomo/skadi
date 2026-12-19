{ lexicon, ... }:
{
  den.aspects.audio = lexicon {
    # on for only real machines
    hosts = [
      "khion"
      "lumi"
    ];
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          pavucontrol
          # PipeWire's Pulse server does not provide pactl.
          pulseaudio
          # AirPods noise control, battery and ear detection. its window is Qt Quick, which reads the
          # theme's QT_STYLE_OVERRIDE=kvantum as a Qt Quick style that doesn't exist and draws nothing.
          (symlinkJoin {
            name = "librepods";
            paths = [ librepods ];
            nativeBuildInputs = [ makeWrapper ];
            postBuild = "wrapProgram $out/bin/librepods --unset QT_STYLE_OVERRIDE";
          })
        ];

        # AirPods send their tap gestures over AVRCP only to a player they can see.
        services.pipewire.wireplumber.extraConfig."51-bluez-avrcp" = {
          "monitor.bluez.properties"."bluez5.dummy-avrcp-player" = true;
        };
      };
  };
}
