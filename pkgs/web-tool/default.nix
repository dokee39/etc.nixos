{ pkgs, duckduckgo-mcp-server }:

pkgs.python3Packages.buildPythonApplication {
  pname = "web-tool";
  version = "0.1.0";
  src = ./.;
  pyproject = true;
  build-system = [ pkgs.python3Packages.hatchling ];
  dependencies = [
    duckduckgo-mcp-server
    pkgs.python3Packages.curl-cffi
    pkgs.python3Packages.trafilatura
  ];
}
