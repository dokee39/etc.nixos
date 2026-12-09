{ lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    clashtui
    impala
  ];

  # Prevent ARP flux between same-subnet NICs from breaking interface-bound connections.
  boot.kernel.sysctl = {
    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;
  };

  networking = {
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
    };

    modemmanager.enable = false;

    wireless.iwd.settings.Settings.AutoConnect = true;

    firewall.trustedInterfaces = [ "tun0" ];
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      MulticastDNS = false;
      LLMNR = false;
    };
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = lib.mkDefault false;
    };
  };

  services.mihomo = {
    enable = true;
    tunMode = true;
    processesInfo = true;
    configFile = "/var/lib/private/mihomo/config.yaml";
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };
}
