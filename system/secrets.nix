{ config, lib, ... }:

{
  config = lib.mkMerge [
    {
      age.secrets.brave-api-key = {
        file = ../secrets/brave-api-key.age;
        owner = config.site.userName;
        mode = "0400";
      };
    }

    (lib.mkIf config.site.desktop.enable {
      age.secrets.anki-sync-key = {
        file = ../secrets/anki-sync-key.age;
        owner = config.site.userName;
        mode = "0400";
      };
    })
  ];
}
