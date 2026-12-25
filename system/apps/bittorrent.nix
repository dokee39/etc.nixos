{ lib, config, pkgs, ... }:

let
  cfg = config.site.apps.bittorrent;
in {
  options.site.apps.bittorrent = {
    enable = lib.mkEnableOption "BitTorrent";

    speed = {
      up = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 500;
        description = "Normal upload speed in KiB/s.";
      };

      down = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 2000;
        description = "Normal download speed in KiB/s.";
      };
    };

    alt-speed = {
      up = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 2000;
        description = "Alternative upload speed in KiB/s.";
      };

      down = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 10000;
        description = "Alternative download speed in KiB/s.";
      };
    };
  };

  config = lib.mkIf cfg.enable (let
    userName = config.site.userName;
    userHome = config.users.users.${userName}.home;
    qbt = config.services.qbittorrent;
    dataDir = "${userHome}/.bittorrent";
    downloadDir = "${dataDir}/downloads";
    incompleteDir = "${dataDir}/.incomplete";
    watchDir = "${dataDir}/watch";
    qbtTunRule = "OUTPUT -o tun0 -m owner --uid-owner ${lib.escapeShellArg qbt.user} -j DROP";
    watchedFoldersFile = pkgs.writeText "watched_folders.json" (builtins.toJSON {
      ${watchDir} = {
        add_torrent_params = { };
        recursive = false;
      };
    });
  in {
    users.users.${userName}.extraGroups = [ qbt.group ];

    systemd.tmpfiles.rules = [
      "d ${userHome}/Downloads 0755 ${userName} users -"
      "L+ ${userHome}/Downloads/bittorrent - - - - ${downloadDir}"
      "L+ ${userHome}/Downloads/torrents - - - - ${watchDir}"
      "d /var/lib/peerbanhelper 0755 root root -"
    ];

    # tmpfiles rejects cross-owner paths under /home; BindPaths needs them before ExecStartPre.
    systemd.services.qbittorrent-setup = {
      before = [ "qbittorrent.service" ];
      requiredBy = [ "qbittorrent.service" ];
      serviceConfig.Type = "oneshot";
      script = ''
        ${pkgs.coreutils}/bin/install -d -m 0755 -o root -g root ${lib.escapeShellArg dataDir}
        ${pkgs.coreutils}/bin/install -d -m 0770 -o ${qbt.user} -g ${qbt.group} \
          ${lib.escapeShellArg downloadDir} \
          ${lib.escapeShellArg incompleteDir} \
          ${lib.escapeShellArg watchDir}
        ${pkgs.coreutils}/bin/install -Dm600 -o ${qbt.user} -g ${qbt.group} \
          ${watchedFoldersFile} \
          ${lib.escapeShellArg "${qbt.profileDir}/qBittorrent/config/watched_folders.json"}
      '';
    };

    systemd.services.qbittorrent = {
      # HACK: Stop qbittorrent before mihomo tears down tun0.
      after = lib.optional config.services.mihomo.enable "mihomo.service";
      restartTriggers = [ watchedFoldersFile ];
      serviceConfig = {
        # ProtectHome=yes blocks BindPaths; one bind mount keeps renames atomic.
        ProtectHome = lib.mkForce "tmpfs";
        BindPaths = [ dataDir ];
        UMask = "0007";
        TimeoutStopSec = lib.mkForce 45;
      };
    };

    services.qbittorrent = {
      enable = true;
      torrentingPort = 51413;

      serverConfig = {
        LegalNotice.Accepted = true;
        Meta.MigrationVersion = 12;

        BitTorrent.Session = {
          DefaultSavePath = downloadDir;
          TempPathEnabled = true;
          TempPath = incompleteDir;
          QueueingSystemEnabled = false;
          ShutdownTimeout = 15;
          GlobalDLSpeedLimit = cfg.speed.down;
          GlobalUPSpeedLimit = cfg.speed.up;
          AlternativeGlobalDLSpeedLimit = cfg.alt-speed.down;
          AlternativeGlobalUPSpeedLimit = cfg.alt-speed.up;
        };

        Network.PortForwardingEnabled = false;

        WebUI = {
          LocalHostAuth = false;
          AuthSubnetWhitelistEnabled = true;
          AuthSubnetWhitelist = "100.64.0.0/10, fd7a:115c:a1e0::/48"; # tailscale
          # Quoted so QSettings does not treat ';' as a comment.
          ServerDomains = "\"localhost;${config.site.hostName};nixos-*;*.taila9e231.ts.net\"";
        };
      };
    };

    virtualisation.oci-containers.containers.peerbanhelper = {
      image = "docker.io/ghostchu/peerbanhelper:latest";
      extraOptions = [
        "--network=host"
        "--label=io.containers.autoupdate=registry"
      ];
      volumes = [ "/var/lib/peerbanhelper:/app/data" ];
      environment.TZ = config.time.timeZone;
    };

    networking.firewall = {
      allowedTCPPorts = [ qbt.torrentingPort ];
      allowedUDPPorts = [ qbt.torrentingPort ];
      interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
        qbt.webuiPort
        9898
      ];
      # HACK: Drop in raw OUTPUT before sing-tun NAT; SO_BINDTODEVICE(tun0) bypasses tun.exclude-uid.
      extraCommands = lib.mkIf config.services.mihomo.enable ''
        ip46tables -t raw -D ${qbtTunRule} 2>/dev/null || true
        ip46tables -t raw -I ${qbtTunRule}
      '';
      extraStopCommands = lib.mkIf config.services.mihomo.enable ''
        ip46tables -t raw -D ${qbtTunRule} 2>/dev/null || true
      '';
    };
  });
}
