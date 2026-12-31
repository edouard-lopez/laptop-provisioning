# Everything x1 and t490 share. Differences go in home/hosts/<hostname>.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  dotfiles = "${config.home.homeDirectory}/dotfiles";
  # Link to the checkout, not to a copy, so editing a dotfile takes effect at once.
  link = path: { source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}"; };
  linkSame = paths: lib.genAttrs paths link;
in
{
  options.laptop.gitSigningKey = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "GPG key ID that signs commits. null leaves ~/.gitconfig.local alone.";
  };

  config = {
    home = {
      username = "ed8";
      homeDirectory = "/home/ed8";
      # Version of the first install. Do not change it when upgrading.
      stateVersion = "26.11";

      packages = with pkgs; [
        bat
        delta
        difftastic
        direnv
        eza
        fd
        fzf
        gh
        gitui
        glab
        go
        highlight
        htop
        jq
        just
        keychain
        nerd-fonts.noto
        ranger
        ripgrep
        tinty
        uv
      ];

      file =
        linkSame [
          ".bashrc"
          ".bcrc"
          ".gitconfig"
          ".gitignore"
          ".http-cheatsheet.md" # read by the htc function
          ".my-posixrc"
          ".vim/coc.vim"
          ".vim/colors" # the themes that tinty downloads
          ".vim/filetype.vim"
          ".vim/plugins.vim"
          ".vim/tinted.vim"
          ".vimrc"
          ".xinputrc"
          ".zshrc"
          "AGENTS.md" # instructions of the coding agents, for every project
        ]
        // {
          ".ssh/config" = link "ssh.config";
          ".tmux" = link ".tmux/.tmux";
          ".tmux.conf" = link ".tmux/.tmux.conf";
          ".vim/autoload/plug.vim".source = "${pkgs.vimPlugins.vim-plug}/plug.vim";
          # The tmux and theme scripts expect tinty here.
          "apps/tinty".source = lib.getExe pkgs.tinty;
          ".gitconfig.local" = lib.mkIf (config.laptop.gitSigningKey != null) {
            text = ''
              [user]
                signingkey = ${config.laptop.gitSigningKey}
            '';
          };
        };

      activation.linkTimers = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run ${lib.getExe pkgs.bash} ${./link-timers.sh} ${dotfiles}
      '';
    };

    # Without this, Home Manager always adds a tray.target unit, which SELinux
    # stops systemd from reading on Fedora. link-timers.sh handles our own units.
    systemd.user.enable = false;

    xdg.configFile = {
      "alacritty/alacritty.toml" = link ".config/alacritty/alacritty.toml";
      "fish/config.fish" = link "config.fish";
      "fish/fish_plugins" = link "fish_plugins";
      "fish/conf.d/abbr.fish" = link "includes/fish/conf.d/abbr.fish";
      "fish/conf.d/asdf.fish" = link "includes/fish/conf.d/asdf.fish";
      "fish/conf.d/dolphin.fish" = link "includes/fish/conf.d/dolphin.fish";
      "fish/conf.d/keychain.fish" = link "includes/fish/conf.d/keychain.fish";
      "tinted-theming" = link "tinted-theming";

      # "00-" loads it first: keychain.fish needs a command installed by Nix.
      "fish/conf.d/00-nix.fish".text = ''
        fish_add_path --global $HOME/.nix-profile/bin
        set --global --append fish_complete_path $HOME/.nix-profile/share/fish/vendor_completions.d
        set --global --export LOCALE_ARCHIVE_2_27 ${pkgs.glibcLocales}/lib/locale/locale-archive
      '';
      "fish/conf.d/01-dotfiles.fish".source = ./fish/dotfiles.fish;
      "nix/nix.conf".text = ''
        experimental-features = nix-command flakes
      '';
    };

    fonts.fontconfig.enable = true;
    news.display = "silent";
  };
}
