{ config, lib, ... }:

{
  imports = [
    ./common.nix
    ./mihomo.nix
  ];

  users.users.${config.site.userName}.extraGroups = [ "networkmanager" ];

  networking = {
    hostName = config.site.hostName;
    firewall.interfaces.${config.services.tailscale.interfaceName} =
      lib.mkIf config.home-manager.users.${config.site.userName}.services.syncthing.enable {
        allowedTCPPorts = [ 22000 ];
        allowedUDPPorts = [ 22000 ];
      };
  };
}
