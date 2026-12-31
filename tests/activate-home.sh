#!/usr/bin/env bash
# Activate a user environment for a throwaway ed8 user, over what install.sh leaves.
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
    for repo in dotfiles tmux-config agents; do
        git clone --quiet "https://github.com/edouard-lopez/$repo.git" ~/projets/ed8/$repo
    done
    ln -s ~/projets/ed8/dotfiles ~/dotfiles
    ln -s ~/dotfiles/.bashrc ~/.bashrc-link && mv --force ~/.bashrc-link ~/.bashrc
    ln -s ~/dotfiles/.tmux/.tmux ~/.tmux
    echo "mine" > ~/.vimrc
    mkdir -p ~/.local/share/icons-in-terminal # as its own install.sh does
    echo "old copy" > ~/.local/share/icons-in-terminal/icons.fish
'

for run in first second; do
    echo "# $run activation"
    # A desktop session has a D-Bus session bus, which dconf needs.
    as_ed8 "/usr/bin/dbus-run-session -- $package/activate"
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
    ~/apps/tinty --version
    . ~/.atuin/bin/env
    grep --quiet "powerline_branch" ~/.local/share/icons-in-terminal/icons.fish
    test -f ~/.local/share/icons-in-terminal/icons.fish.before-nix
'

# Terminal tools
"$package/home-path/bin/asdf" --version
"$package/home-path/bin/atuin" --version
test -f "$package/home-path/share/fonts/truetype/icons-in-terminal.ttf"

# Papirus
as_ed8 '
    test -f ~/.local/share/icons/Papirus-Dark/index.theme
    grep --quiet --text Papirus-Dark ~/.config/dconf/user
'
readlink "$package/home-files/.local/share/icons/Papirus/48x48/places/folder.svg" | grep '^folder-blue'

# Instructions for coding agents, and those they refer to
as_ed8 '
    for file in .claude/CLAUDE.md .copilot/copilot-instructions.md; do
        cmp ~/projets/ed8/agents/AGENTS.md ~/"$file"
        test -f ~/"${file%%/*}/instructions/fish.instructions.md"
    done
'

# The expected password comes from LessPass itself: a wrong one would lock you out of accounts.
lesspass=$package/home-path/bin/lesspass
test "$("$lesspass" site login masterpassword)" = 'cp$=}`taN2LZ=PF@'
LESSPASS_MASTER_PASSWORD=masterpassword "$lesspass" --only-fingerprint
echo 'Activation works'
