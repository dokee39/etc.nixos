{ lib, config, ... }:

let
  cfg = config.terra.apps.transmission;
in {
  options.terra.apps.transmission = {
    enable = lib.mkEnableOption "Transmission";

    speed = {
      up = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 500;
        description = "Normal upload speed in kB/s.";
      };

      down = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 2000;
        description = "Normal download speed in kB/s.";
      };
    };

    alt-speed = {
      up = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 2000;
        description = "Alternative upload speed in kB/s.";
      };

      down = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 10000;
        description = "Alternative download speed in kB/s.";
      };
    };
  };

  config = lib.mkIf cfg.enable (let
    userName = config.terra.userName;
  in {
    age.secrets.transmission-rpc.file = ../../secrets/transmission-rpc.age;
    age.secrets.flood-env.file = ../../secrets/flood-env.age;

    users.users.${userName}.extraGroups = [ "transmission" ];
    systemd.tmpfiles.rules = [
      "d /home/${userName}/Downloads 0755 ${userName} users -"
      "L+ /home/${userName}/Downloads/transmission - - - - ${config.services.transmission.settings.download-dir}"
      "L+ /home/${userName}/Downloads/torrents - - - - ${config.services.transmission.settings.watch-dir}"
      "d /var/lib/peerbanhelper 0755 root root -"
    ];

    systemd.services.transmission.serviceConfig.StateDirectoryMode = "770";
    # HACK: separate bind mounts force cross-mount copies instead of renames.
    systemd.services.transmission.serviceConfig.BindPaths = lib.mkForce [
      "/home/${userName}/.transmission"
      "/run"
    ];
    # HACK: nixpkgs misses requiredBy on transmission-setup, so it never runs.
    systemd.services.transmission-setup.requiredBy = [ "transmission.service" ];

    virtualisation.oci-containers.containers.peerbanhelper = {
      image = "docker.io/ghostchu/peerbanhelper:latest";
      autoStart = true;
      extraOptions = [
        "--network=host"
        "--label=io.containers.autoupdate=registry"
      ];
      volumes = [ "/var/lib/peerbanhelper:/app/data" ];
      environment.TZ = "Asia/Shanghai";
    };

    services.transmission = {
      enable = true;
      openPeerPorts = true;
      downloadDirPermissions = "770";

      settings = {
        bind-address-ipv6 = "::";

        rpc-bind-address = "::";
        rpc-whitelist = "127.0.0.1,::1,100.*.*.*,fd7a:115c:a1e0:*"; # tailscale
        umask = "002";

        download-dir = "/home/${userName}/.transmission/downloads";
        incomplete-dir-enabled = true;
        incomplete-dir = "/home/${userName}/.transmission/.incomplete";
        watch-dir-enabled = true;
        watch-dir = "/home/${userName}/.transmission/watch";
        trash-original-torrent-files = true;

        speed-limit-up = cfg.speed.up;
        speed-limit-up-enabled = true;
        speed-limit-down = cfg.speed.down;
        speed-limit-down-enabled = true;

        alt-speed-up = cfg.alt-speed.up;
        alt-speed-down = cfg.alt-speed.down;
        alt-speed-enabled = false;

        rpc-authentication-required = true;

        blocklist-enabled = true;
        blocklist-updates-enabled = true;
        blocklist-url = "https://raw.githubusercontent.com/PBH-BTN/BTN-Collected-Rules/master/combine/all.txt";
      };
    } // { credentialsFile = config.age.secrets.transmission-rpc.path; };

    services.flood = {
      enable = true;
      host = "0.0.0.0";
      extraArgs = [ "--trurl=http://localhost:9091/transmission/rpc" ];
    };

    networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
      3000
      9091
      9898
    ];

    systemd.services.flood.serviceConfig.EnvironmentFile =
      [ config.age.secrets.flood-env.path ];
  });
}
