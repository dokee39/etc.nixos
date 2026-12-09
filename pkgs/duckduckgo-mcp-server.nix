{ pkgs, source }:

pkgs.python3Packages.buildPythonPackage {
  pname = "duckduckgo-mcp-server";
  version = source.version;
  src = pkgs.fetchFromGitHub {
    owner = source.owner;
    repo  = source.repo;
    rev   = source.rev;
    hash  = source.hash;
  };

  pyproject = true;
  build-system = [ pkgs.python3Packages.hatchling ];
  dependencies = with pkgs.python3Packages; [
    beautifulsoup4
    httpx
    httpcore
    mcp
    curl-cffi
  ] ++ mcp.optional-dependencies.cli;
  doCheck = false;
}
