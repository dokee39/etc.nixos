{ pkgs, inputs, sources, ... }:

let
  duckduckgo-mcp-server = pkgs.callPackage ./duckduckgo-mcp-server.nix {
    source = sources.duckduckgo-mcp-server;
  };
in {
  clice = pkgs.callPackage ./clice.nix {
    source = sources.clice;
  };

  mikan = pkgs.callPackage ./mikan.nix {
    source = sources.mikan;
  };

  aegisub = pkgs.callPackage ./aegisub.nix {
    source = sources.aegisub;
  };

  "nautilus-image-converter" = pkgs.callPackage ./nautilus-image-converter.nix {
    src = inputs."nautilus-image-converter";
  };

  inherit duckduckgo-mcp-server;

  web-tool = pkgs.callPackage ./web-tool {
    inherit duckduckgo-mcp-server;
  };

  faster-jk-nvim = pkgs.vimUtils.buildVimPlugin {
    pname = "faster-jk.nvim";
    version = "unstable";
    src = ./nvim-plugins/faster-jk.nvim;
  };

  repeatmove-nvim = pkgs.vimUtils.buildVimPlugin {
    pname = "repeatmove.nvim";
    version = "unstable";
    src = ./nvim-plugins/repeatmove.nvim;
  };

  ranger-like-yazi = pkgs.yaziPlugins.mkYaziPlugin {
    pname = "ranger-like.yazi";
    version = "unstable";
    src = ./yazi-plugins/ranger-like.yazi;
  };
}
