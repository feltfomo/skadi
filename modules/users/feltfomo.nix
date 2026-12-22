{
  den,
  ...
}:
{
  den.aspects.feltfomo = {
    includes = with den.aspects; [
      (den.batteries.user-avatar ./_avatars/feltfomo.jpg)
      (den.batteries.user-shell "fish")
      den.batteries.primary-user
      den.batteries.define-user
      native-debugging
      bootstrap-repos
      boot-theme-live
      jvm-development
      lua-development
      nix-development
      discord-phoenix
      screen-capture
      prismlauncher
      save-garage
      github-token
      claude-code
      ct-terminal
      image-tools
      qbittorrent
      steam-theme
      steam-tools
      translation
      zen-browser
      proton-vpn
      sops-tools
      winetricks
      chiaki-ng
      gtk-theme
      spicetify
      superfile
      tty-clock
      arx-theme
      appimage
      hyprland
      noctalia
      obsidian
      rayburst
      spotatui
      vscodium
      ayugram
      equibop
      ghostty
      lazygit
      luciole
      mangowm
      nushell
      theming
      umbriel
      wooting
      enishi
      knack
      devenv
      rscode
      fuzzel
      heroic
      python
      tablet
      thunar
      brave
      codex
      herdr
      kitty
      lunar
      pinax
      qt-hm
      shell
      idea
      niri
      nvim
      helix
      dms
      arx
      obs
      osu
      rex
      vlc
      zed
      gh
      pi
    ];

    nixos =
      {
        config,
        ...
      }:
      {
        sops.secrets."feltfomo-password".neededForUsers = true;
        skadi.provision.secrets.feltfomo-password = {
          method = "mkpasswd";
          prompt = "login password for feltfomo";
        };

        users.users.feltfomo = {
          group = "feltfomo";
          linger = true;
          # an unprovisioned feltfomo-password leaves the account without a login
          # run `nixos-rebuild test` and verify a fresh tty before switching
          hashedPasswordFile = config.sops.secrets."feltfomo-password".path;
          extraGroups = [
            "ydotool"
            "docker"
            "uinput"
            "video"
            "input"
          ];
          # system.nix disables password auth, so khion uses feltfomo's github key
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINKAWZ+4L7E0osgTA8eybrsmUoTUtBSzEaE4ytD+rcPO 241195017+feltfomo@users.noreply.github.com"
          ];
        };
        users.groups.feltfomo = { };

        # ssh can't ask about an unknown host from an agent or a service, so
        # github's key can't wait for a first interactive connection.
        programs.ssh.knownHosts."github.com".publicKey =
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

        # sudo nixos-rebuild evaluates as root, which fetches private inputs the store doesn't have yet.
        programs.ssh.extraConfig = ''
          Match host github.com localuser root
            IdentityFile /home/feltfomo/.ssh/id_ed25519
            IdentitiesOnly yes
        '';
      };

    homeManager = {
      programs.git = {
        enable = true;
        settings.user = {
          name = "feltfomo";
          email = "241195017+feltfomo@users.noreply.github.com";
        };
      };

      # the same identity as git's, so commits jj pushes to GitHub read as the same author.
      programs.jujutsu = {
        enable = true;
        settings = {
          user = {
            name = "feltfomo";
            email = "241195017+feltfomo@users.noreply.github.com";
          };
          revset-aliases."trunk()" =
            ''coalesce(present(main@origin), latest(remote_bookmarks(exact:"main")), root())'';
          # an agent has no terminal to edit in, so its jj fails at once and says what to pass.
          "--scope" = [
            {
              "--when".environments = [ "CLAUDECODE=1" ];
              ui.editor = [
                "sh"
                "-c"
                "echo 'this jj command wants an editor, and an agent has none: give the message with -m' >&2; exit 1"
              ];
            }
          ];
        };
      };

      services.ssh-agent.enable = true;
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        settings = {
          "*".AddKeysToAgent = "yes";
          "github.com" = {
            IdentityFile = "~/.ssh/id_ed25519";
            IdentitiesOnly = true;
          };
        };
      };

    };
  };
}
