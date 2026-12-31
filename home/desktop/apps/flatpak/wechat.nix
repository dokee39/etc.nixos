{ pkgs, sources, ... }:

let
  appId = sources.wechat.appId;
  launcher = pkgs.writeShellApplication {
    name = "wechat";
    runtimeInputs = [ pkgs.flatpak ];
    text = ''
      flatpak run --user ${appId} "$@"
    '';
  };
in
{
  home.packages = [ launcher ];

  services.flatpak = {
    packages = [ { inherit (sources.wechat) appId origin commit; } ];
    overrides.${appId} = {
      Context.filesystems = [ "xdg-download" "xdg-pictures" ];
      # Bundled Qt (< 6.7) ignores QT_IM_MODULES and does not auto-bind text-input-v3.
      Environment.QT_IM_MODULE = "text-input-unstable-v3";
    };
  };
}
