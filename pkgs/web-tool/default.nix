{ pkgs }:

let
  python = pkgs.python3.withPackages (ps: with ps; [
    curl-cffi
    trafilatura
  ]);
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "web-tool";
  version = "0.1.0";
  src = ./.;
  dontBuild = true;
  nativeBuildInputs = [ pkgs.makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin $out/libexec/web-tool
    cp cli.py filter_utils.py $out/libexec/web-tool/
    makeWrapper ${python}/bin/python3 $out/bin/web-tool \
      --set PYTHONNOUSERSITE true \
      --set PYTHONPATH $out/libexec/web-tool \
      --add-flags $out/libexec/web-tool/cli.py
  '';
}
