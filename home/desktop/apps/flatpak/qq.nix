{ lib, pkgs, sources, ... }:

let
  appId = sources.qq.appId;
  launcher = pkgs.writeShellApplication {
    name = "qq";
    runtimeInputs = with pkgs; [ coreutils findutils gnugrep flatpak ];
    text = ''
      dir="$HOME/.var/app/${appId}/config/QQ/versions"

      is_running() {
        local running
        running="$(flatpak ps --columns=application)" || return 0
        grep -Fxq ${lib.escapeShellArg appId} <<< "$running"
      }

      # Drop hot-updates while keeping versions/ writable for Flatpak upgrades.
      cleanup_versions() {
        if [[ -d "$dir" ]] && ! is_running; then
          find "$dir" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
        fi
      }

      cleanup_versions
      trap cleanup_versions EXIT

      flatpak run --user ${lib.escapeShellArg appId} "$@"
    '';
  };
  desktopItem = pkgs.makeDesktopItem {
    name = appId;
    desktopName = "QQ";
    exec = "${lib.getExe launcher} %U";
    icon = appId;
    categories = [ "Network" "InstantMessaging" ];
    startupWMClass = "QQ";
    extraConfig = {
      X-Flatpak = appId;
    };
  };
in
{
  home.packages = [ launcher ];

  services.flatpak = {
    packages = [ { inherit (sources.qq) appId origin commit; } ];
    overrides.${appId}.Context.filesystems = [ "xdg-pictures" ];
  };

  # Shadow Flatpak's exported desktop entry via XDG_DATA_HOME.
  xdg.dataFile."applications/${appId}.desktop".source =
    "${desktopItem}/share/applications/${appId}.desktop";
}
