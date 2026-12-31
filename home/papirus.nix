# Papirus icon theme, with colored folders, for Cinnamon and GNOME.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  papirus = pkgs.papirus-icon-theme.override { color = config.laptop.folderColor; };
  iconTheme.icon-theme = "Papirus-Dark";
in
{
  options.laptop.folderColor = lib.mkOption {
    type = lib.types.str;
    default = "blue";
    example = "green";
    description = "Color of the Papirus folders, among those that `papirus-folders --list` shows.";
  };

  config = {
    # Desktops search ~/.local/share/icons, but not the Nix profile.
    xdg.dataFile = lib.genAttrs' [ "Papirus" "Papirus-Dark" "Papirus-Light" ] (
      name: lib.nameValuePair "icons/${name}" { source = "${papirus}/share/icons/${name}"; }
    );

    dconf.settings = {
      "org/cinnamon/desktop/interface" = iconTheme;
      "org/gnome/desktop/interface" = iconTheme;
    };
  };
}
