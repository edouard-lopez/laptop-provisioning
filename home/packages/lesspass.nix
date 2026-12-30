# LessPass CLI from PyPI. Nixpkgs only has 9.1.9, without the --only-fingerprint
# option that the lp fish function uses. To upgrade, change version and hash:
#   nix store prefetch-file https://pypi.org/packages/source/l/lesspass/lesspass-<version>.tar.gz
{
  lib,
  fetchPypi,
  python3Packages,
}:
python3Packages.buildPythonApplication rec {
  pname = "lesspass";
  version = "10.3.1";
  pyproject = true;

  src = fetchPypi {
    inherit pname version;
    hash = "sha256-HObRC7cNc2VYPtmLbIO1k0Q+hLHom1NDwj5c6neUO0w=";
  };

  build-system = [ python3Packages.setuptools ];
  dependencies = [ python3Packages.requests ];

  pythonImportsCheck = [ "lesspass.core" ];

  meta = {
    description = "Stateless password manager";
    homepage = "https://github.com/lesspass/lesspass";
    license = lib.licenses.gpl3Only;
    mainProgram = "lesspass";
  };
}
