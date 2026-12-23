{ lib, osConfig, ... }:

{
  home.file.".local/bin" = {
    source = ./scripts;
    recursive = true;
  };

  home.sessionVariables = {
    NIXPKGS_ALLOW_UNFREE = "1";

    PAGER = "less";
    EDITOR = "nvim";
    VISUAL = "nvim";
    TERMINAL = "kitty";

    SCONSFLAGS = "-j8";
    MAKEFLAGS = "-j";
  } // lib.optionalAttrs (
    osConfig.site.desktop.enable
    && osConfig.site.gpu.internal.igpuEnabled
    && osConfig.site.gpu.igpu.vendor == "intel"
  ) {
    LIBVA_DRIVER_NAME = "iHD";
  } // lib.optionalAttrs (
    osConfig.site.desktop.enable
    && osConfig.site.gpu.internal.igpuEnabled
    && osConfig.site.gpu.igpu.vendor == "amd"
  ) {
    LIBVA_DRIVER_NAME = "radeonsi";
  } // lib.optionalAttrs (
    osConfig.site.desktop.enable
    && !osConfig.site.gpu.internal.igpuEnabled
    && osConfig.site.gpu.internal.nvidiaEnabled
  ) {
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
  } // lib.optionalAttrs osConfig.site.desktop.enable {
    NIXOS_OZONE_WL = "1";
  };
}
