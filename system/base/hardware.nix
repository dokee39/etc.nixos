{ config, lib, pkgs, ... }:

{
  options.terra.hardware.hasBattery = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Whether the host has a built-in battery, excluding peripheral batteries.";
  };

  config = {
    hardware.enableRedistributableFirmware = true;
    hardware.i2c.enable = true;

    # HACK: Restore ALSA Master state; soft-mixer leaves its boot-time mute untouched.
    hardware.alsa.enablePersistence = true;

    hardware.bluetooth.enable = true;
    hardware.bluetooth.settings = {
      LE = {
        MinConnectionInterval = 7;
        MaxConnectionInterval = 9;
        ConnectionLatency = 0;
      };
    };

    hardware.xpadneo = {
      enable = true;
      settings.disabled_deadzones = 1;
    };

    services.udev.packages = [ pkgs.platformio-core.udev ];

    services.udisks2 = {
      enable = true;
      settings."mount_options.conf" = {
        defaults = {
          "ntfs:ntfs3_defaults" =
            "uid=$UID,gid=$GID,fmask=0133,dmask=0022,windows_names,prealloc,force";
          "ntfs:ntfs3_allow" =
            "uid=$UID,gid=$GID,umask,dmask,fmask,iocharset,discard,nodiscard,sparse,nosparse,hidden,nohidden,sys_immutable,nosys_immutable,showmeta,noshowmeta,prealloc,noprealloc,hide_dot_files,nohide_dot_files,windows_names,nocase,case,force";
          ntfs_drivers = "ntfs3";
        };
      };
    };

    services.upower = {
      enable = config.terra.hardware.hasBattery;
      percentageLow = 36;
      percentageCritical = 10;
      percentageAction = 5;
    };
    services.auto-cpufreq.enable = true;
  };
}
