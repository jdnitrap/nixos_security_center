{ lib, stdenvNoCC }:
stdenvNoCC.mkDerivation {
  pname = "security-center-ui";
  version = "0.1.0";
  src = ./src;
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r . $out/
    runHook postInstall
  '';
  meta = {
    description = "Local UI assets for NixOS Security Center";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}
