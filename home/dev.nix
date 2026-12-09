{ pkgs, customPackages, ... }:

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

    # Other
    lua5_4
    typst

    # Utils
    gh
    tokei
  ];
}
