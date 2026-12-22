{ ... }: {
  imports = [ ./hardware.nix ];

  terra = {
    userName = "user_name";
    hardware.hasBattery = false;

    boot.grubTimeOut = 1;

    maintenance.autoUpgrade = {
      enable = false;
      mode = "boot";
    };

    desktop = {
      enable = false;
      monitors."eDP-1" = {
        primary = false;
        mode = {
          width = 1920;
          height = 1080;
          refresh = null;
        };
        position = { x = 0; y = 0; };
        scale = 1;
        transform = { rotation = 0; flipped = false; };
      };
    };

    gpu = {
      igpu = {
        enable = false;
        vendor = null;
        busId = null;
      };
      nvidia = {
        enable = false;
        busId = null;
      };
    };

    apps = {
      bittorrent = {
        enable = false;
        speed = { up = 500; down = 2000; };
        alt-speed = { up = 2000; down = 10000; };
      };
    };
  };
}
