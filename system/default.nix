{ config, pkgs, lib, ... }:

let
  cfg = config.terra;
  sshKeys = import ../secrets/keys.nix;
in {
  imports = [
    ./apps
    ./base
    ./network
    ./desktop.nix
    ./virtualisation.nix
    ./nix.nix
  ];

  options.terra = {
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

    age.secrets.brave-api-key = {
      file = ../secrets/brave-api-key.age;
      owner = cfg.userName;
      mode = "0400";
    };

    time.timeZone = "Asia/Shanghai";
    i18n.defaultLocale = "en_GB.UTF-8";
  };
}
