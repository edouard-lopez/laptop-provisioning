#!/usr/bin/env bash
# Run the install.sh of the dotfiles for a throwaway ed8 user, then activate a user
# environment over it: this is the migration of an existing laptop.
# CI only: it creates that user. Usage: tests/activate-home.sh <activation package>
set -euo pipefail

[[ ${CI:-} == true ]] || { echo 'This creates a user: run it in CI only.' >&2; exit 1; }
package=$(readlink --canonicalize "$1")
cd / # ed8 cannot read the checkout

sudo useradd --create-home --shell /bin/bash ed8
as_ed8() {
    sudo --user ed8 env --ignore-environment HOME=/home/ed8 USER=ed8 PATH="$PATH" \
        HOME_MANAGER_BACKUP_EXT=before-nix bash -euc "$1"
}

as_ed8 '
    mkdir -p ~/projets/ed8
    for repo in dotfiles tmux-config; do
        git clone --quiet "https://github.com/edouard-lopez/$repo.git" ~/projets/ed8/$repo
    done
    ln -s ~/projets/ed8/dotfiles ~/dotfiles

    # The last install.sh used on the laptops, even if the dotfiles no longer have it.
    git -C ~/dotfiles checkout --quiet 9a77622 -- install.sh
    mkdir -p ~/.config/fish ~/.ssh ~/.vim
    bash ~/dotfiles/install.sh
    test "$(readlink ~/.bashrc)" = ~/dotfiles/.bashrc
    test -f ~/.config/fish/conf.d/abbr.fish

    rm ~/.vimrc && echo "mine" > ~/.vimrc
'

for run in first second; do
    echo "# $run activation"
    as_ed8 "$package/activate"
done

as_ed8 '
    grep --quiet mine ~/.vimrc.before-nix
    # Every managed file leads to an existing one. tinty creates the vim colors later.
    cd '"$package"'/home-files
    find . -type l ! -path ./.vim/colors | while read -r file; do
        test -e ~/"$file" || { echo "Broken link: $file"; exit 1; }
    done
    test "$(readlink --canonicalize ~/.tmux/toggle_mouse.sh)" = ~/projets/ed8/tmux-config/.tmux/toggle_mouse.sh
    test "$(readlink ~/.config/systemd/user/tinty-theme.timer)" = ~/dotfiles/systemd/tinty-theme.timer
    for file in AGENTS.md .http-cheatsheet.md; do test ~/"$file" -ef ~/dotfiles/"$file"; done
    test ~/.config/fish/conf.d/abbr.fish -ef ~/dotfiles/includes/fish/conf.d/abbr.fish
    ~/apps/tinty --version
'
echo 'Activation works'
