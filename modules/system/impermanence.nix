{ inputs, furnishRuntime, ... }:
{
  # impermanence declares no nixpkgs input, so there is nothing to follow.
  flake-file.inputs.impermanence.url = "github:nix-community/impermanence";

  den.aspects.impermanence.nixos =
    {
      config,
      lib,
      persistence,
      ...
    }:
    let
      mergePaths = entries: {
        directories = lib.concatMap (entry: entry.directories or [ ]) entries;
        files = lib.concatMap (entry: entry.files or [ ]) entries;
      };
      systemPersistence = mergePaths persistence;
    in
    {
      imports = [
        inputs.impermanence.nixosModules.impermanence
        furnishRuntime
      ];

      fileSystems."/persist".neededForBoot = true;
      fileSystems."/home".neededForBoot = true;

      # the root rollback replaces @ on every boot, so the ledger lives on /persist.
      lexicon.furnish.state = {
        path = "/persist/var/lib/furnish";
        durability = "durable";
        requiresMountsFor = [ "/persist" ];
      };

      assertions =
        let
          cfg = config.lexicon.furnish;
          inherit (cfg) state;
          declared = lib.attrNames config.fileSystems;
          encloses =
            mount: state.path == mount || lib.hasPrefix (lib.removeSuffix "/" mount + "/") state.path;
          enclosing = lib.foldl' (
            best: mount: if builtins.stringLength mount > builtins.stringLength best then mount else best
          ) "/" (lib.filter encloses declared);
        in
        # /home is the @home subvolume, which the rollback never touches. a
        # per-user entry would mount an empty /persist copy over live data.
        [
          {
            assertion =
              builtins.all (entry: !(entry ? users)) persistence
              && config.environment.persistence."/persist".users == { };
            message = "persistence entries cover the wiped root only; /home already persists on @home";
          }
        ]
        ++ lib.optionals cfg.enable [
          {
            # durable state requires its enclosing filesystem at boot.
            assertion =
              state.durability != "durable"
              || (config.fileSystems ? ${enclosing} && config.fileSystems.${enclosing}.neededForBoot);
            message = "lexicon.furnish.state.durability is \"durable\" but the filesystem carrying ${state.path} (${enclosing}) is not declared with neededForBoot";
          }
        ];

      boot.initrd.systemd.services.rollback = {
        description = "Rollback Btrfs root subvolume to blank";
        wantedBy = [ "initrd.target" ];
        after = [ "systemd-cryptsetup@cryptroot.service" ];
        before = [ "sysroot.mount" ];
        unitConfig.DefaultDependencies = "no";
        serviceConfig.Type = "oneshot";
        script = ''
          mkdir -p /mnt
          mount -t btrfs /dev/mapper/cryptroot /mnt
          if [ -e /mnt/@ ]; then
            mkdir -p /mnt/@old
            timestamp=$(date --date="@$(stat -c %Y /mnt/@)" "+%Y-%m-%d_%H:%M:%S")
            mv /mnt/@ "/mnt/@old/$timestamp"
          fi
          echo "Creating fresh @ subvolume from @blank..."
          btrfs subvolume snapshot /mnt/@blank /mnt/@

          old_roots=(/mnt/@old/*)
          if [ -e "''${old_roots[0]}" ]; then
            while [ "''${#old_roots[@]}" -gt 5 ]; do
              oldest="''${old_roots[0]}"
              echo "Deleting expired root $oldest..."
              if ! btrfs subvolume delete -R "$oldest"; then
                echo "Failed to delete $oldest; leaving remaining roots in place" >&2
                break
              fi
              old_roots=("''${old_roots[@]:1}")
            done
          fi
          umount /mnt
        '';
      };

      environment.persistence."/persist" = {
        hideMounts = true;
        directories = [
          "/var/lib/systemd/coredump"
          "/var/lib/bluetooth"
          "/var/lib/nixos"
          "/etc/nixos"
          "/etc/skadi"
          "/var/log"
        ]
        ++ systemPersistence.directories;
        files = [
          "/etc/ssh/ssh_host_ed25519_key.pub"
          "/etc/ssh/ssh_host_ed25519_key"
          "/etc/ssh/ssh_host_rsa_key.pub"
          "/etc/ssh/ssh_host_rsa_key"
          "/etc/machine-id"
        ]
        ++ systemPersistence.files;
      };
    };
}
