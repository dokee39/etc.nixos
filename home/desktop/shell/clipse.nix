{ pkgs, osConfig, ... }:

{
  home.packages = [ pkgs.wl-clipboard ];

  services.clipse = {
    enable = true;

    settings = {
      keyBindings = {
        up = "k";
        down = "j";
        prevPage = "h";
        nextPage = "l";
        home = "g";
        end = "G";
        preview = "tab";
        remove = "d";
        selectDown = "space,J";
        selectUp = "K";
        togglePinned = "P";
        quit = "esc,q";
      };

      imageDisplay = let
        desktop = osConfig.site.desktop;
        scale = desktop.monitors.${desktop.primaryMonitor}.scale;
      in {
        type = "kitty";
        scaleX = builtins.floor (9 * scale);
        scaleY = builtins.floor (16 * scale);
        heightCut = 6;
      };
    };
  };
}
