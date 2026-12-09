{ config, pkgs, lib, ... }:

{
  config = lib.mkIf config.terra.desktop.enable {
    # Load ntsync for Wine/Proton until nixpkgs enables it by default.
    boot.kernelModules = [ "ntsync" ];

    programs.steam = {
      enable = true;
      protontricks.enable = true;
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      extraCompatPackages = with pkgs; [
        proton-ge-bin
        dwproton-bin
      ];
    };

    programs.gamemode.enable = true;
  };
}
