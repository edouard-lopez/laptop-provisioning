# asdf, atuin and icons-in-terminal, which the dotfiles load.
{ pkgs, ... }:
let
  icons-in-terminal = pkgs.callPackage ./packages/icons-in-terminal.nix { };
in
{
  home.packages = [
    pkgs.asdf-vm
    pkgs.atuin
    icons-in-terminal
  ];

  home.file.".atuin/bin/env".source = ./atuin/env;

  xdg.dataFile."icons-in-terminal" = {
    source = "${icons-in-terminal}/share/icons-in-terminal";
    recursive = true; # keep the files that its install.sh copied there
  };
}
