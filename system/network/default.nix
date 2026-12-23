{ config, lib, ... }:

{
  imports = [
    ./common.nix
    ./mihomo.nix
  ];

  users.users.${config.site.userName}.extraGroups = [ "networkmanager" ];

  networking = {
    hostName = config.site.hostName;
    proxy = {
      default = lib.mkDefault "http://127.0.0.1:7890";
      noProxy = lib.mkDefault "127.0.0.1,localhost,0.0.0.0,::1,api.noctalia.dev";
    };
    firewall.interfaces.${config.services.tailscale.interfaceName} =
      lib.mkIf config.home-manager.users.${config.site.userName}.services.syncthing.enable {
        allowedTCPPorts = [ 22000 ];
        allowedUDPPorts = [ 22000 ];
      };
  };
}
