{ config, pkgs, customPackages, ... }:

{
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;

    stdlib = ''
      if declare -F use_flake >/dev/null && ! declare -F _orig_use_flake >/dev/null; then
        eval "_orig_$(declare -f use_flake)"
        use_flake() {
          _orig_use_flake "$@" || return $?

          local name="default"
          if [[ ''${1:-} == *#* && -n ''${1##*#} ]]; then
            name=''${1##*#}
          fi

          export DEVSHELL_NAME=$name
        }
      fi
    '';
  };

  programs.go = {
    enable = true;
    package = null;
    env = {
      GOPATH = "${config.xdg.dataHome}/go";
      GOMODCACHE = "${config.xdg.cacheHome}/go/mod";
      GOBIN = config.xdg.binHome;
    };
  };

  xdg.configFile."gdb/gdbinit".text = ''
    set confirm off
    set pagination off
    set history save on
    set history size 10000
    set history filename ${config.xdg.stateHome}/gdb_history
    set print pretty on
    set print asm-demangle on
  '';

  home.packages = with pkgs; [
    pkg-config

    # C/C++
    clang
    customPackages.clice
    gnumake
    cmake
    bear

    # Rust
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer

    # Embedded
    probe-rs-tools
    tio

    # Other
    lua5_4
    typst

    # Utils
    gh
    tokei
  ];
}
