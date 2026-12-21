{ lexicon, ... }:
{
  den.aspects.save-garage = lexicon {
    package = pkgs: pkgs.callPackage ./_package.nix { };
    nixos = {
      # the ps5 connects back on fixed ports: control and data on tcp, its search on udp.
      networking.firewall = {
        allowedTCPPorts = [
          1004
          1005
        ];
        allowedUDPPorts = [ 1006 ];
      };
      # save garage runs as the user, and linux keeps ports below 1024 for root.
      boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 1004;
    };
  };
}
