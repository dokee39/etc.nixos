{ config, pkgs, lib, ... }:

let
  cfg = config.site;
  sshKeys = import ../secrets/keys.nix;
in {
  imports = [
    ./apps
    ./base
    ./network
    ./desktop.nix
    ./secrets.nix
    ./virtualisation.nix
    ./nix.nix
  ];

  options.site = {
    userName = lib.mkOption {
      type = lib.types.str;
      description = "User name";
    };
    hostName = lib.mkOption {
      type = lib.types.str;
      description = "Host name";
    };
  };

  config = {
    users.users.${cfg.userName} = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "storage"
        "power"
        "audio"
        "video"
        "dialout"
        "input"
        "i2c"
      ];
      shell = pkgs.fish;
      openssh.authorizedKeys.keys = sshKeys.users;
    };

    time.timeZone = "Asia/Shanghai";
    i18n.defaultLocale = "en_GB.UTF-8";
  };
}
