# Icon font, and the icon names as variables for each shell. Not in Nixpkgs.
# Upstream has no releases. To upgrade, change rev, version (its date) and hash:
#   nix flake prefetch github:sebastiencs/icons-in-terminal/<rev>
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "icons-in-terminal";
  version = "0-unstable-2017-07-27";

  src = fetchFromGitHub {
    owner = "sebastiencs";
    repo = "icons-in-terminal";
    rev = "b12286d0d8bf9793a1599a737faa4d64435193f1";
    hash = "sha256-toaxqr66HPL465CD3Zy65vfTfcUhT3Lql04/pZdKgfY=";
  };

  # build/ is committed upstream, so there is nothing to compile.
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -D --mode=644 --target-directory=$out/share/fonts/truetype build/icons-in-terminal.ttf
    install -D --mode=644 --target-directory=$out/share/icons-in-terminal build/icons* build/mapping.txt
    runHook postInstall
  '';

  meta = {
    description = "Icon fonts merged into one for the terminal";
    homepage = "https://github.com/sebastiencs/icons-in-terminal";
    license = lib.licenses.mit;
  };
}
