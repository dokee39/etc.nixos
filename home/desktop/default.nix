{ pkgs, inputs, customPackages, ... }:

{
  imports = [
    ./services/fcitx5
    ./services/downloads-sorter.nix
    ./services/pipewire.nix
    ./services/syncthing.nix
    ./shell/clipse.nix
    ./shell/clip-tts.nix
    ./shell/launcher.nix
    ./shell/noctalia.nix
    ./theme/fontconfig.nix
    ./theme/gtk-qt-theme.nix
    ./wm/niri
    ./apps/aegisub.nix
    ./apps/flatpak
    ./apps/kitty.nix
    ./apps/misc.nix
    ./apps/nautilus.nix
    ./apps/mpv.nix
    ./apps/mpd
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplicationPackages = with pkgs; [
      imv
      mpv
      google-chrome
    ];
    defaultApplications = {
      "inode/directory" = [ "org.gnome.Nautilus.desktop" ];
    };
  };

  home.packages =
    (with pkgs; [
      ddcutil
      playerctl
      brightnessctl
      pulsemixer
      hyprpicker

      google-chrome
      pinta
      osu-lazer-bin
      inputs.aagl.packages.${pkgs.stdenv.hostPlatform.system}.anime-game-launcher
    ])
    ++ (with customPackages; [
      mikan
      aegisub
    ]);
}
