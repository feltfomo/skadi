{
  lexicon,
  ...
}:
{
  den.aspects.ghostty = lexicon {
    package = pkgs: pkgs.ghostty;
    furnish = {
      users = [ "feltfomo" ];
      directories = [
        {
          source = ./config;
          destination = ".config/ghostty";
        }
      ];
    };
    theme =
      { pkgs, ... }:
      let
        reload = pkgs.writeShellApplication {
          name = "ghostty-reload-theme";
          runtimeInputs = with pkgs; [
            coreutils
            nushell
            procps
            glib
          ];
          text = "exec nu --no-config-file ${./reload.nu}";
        };
      in
      {
        users = [ "feltfomo" ];
        id = "ghostty";
        output = ".config/ghostty/themes/reactive.conf";
        reload = "${reload}/bin/ghostty-reload-theme";
        template = ./config/themes/reactive.conf;
      };
  };
}
