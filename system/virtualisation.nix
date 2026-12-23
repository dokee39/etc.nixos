{ config, ... }:

{
  config = {
    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };

    users.users.${config.site.userName}.extraGroups = [ "podman" ];

    networking.firewall.trustedInterfaces = [ "podman0" ];

    systemd.timers.podman-auto-update.wantedBy = [ "timers.target" ];
  };

}
