#!/usr/bin/env bash
# Link the systemd units of the dotfiles and enable the tinty timer.
# Usage: link-timers.sh <dotfiles directory>
#
# Home Manager would link them through /nix/store, where SELinux stops systemd
# from reading them on Fedora: https://bugzilla.redhat.com/show_bug.cgi?id=2416675
set -euo pipefail

dotfiles=$1
units="$HOME/.config/systemd/user"
systemctl=${SYSTEMCTL:-/usr/bin/systemctl}

mkdir -p "$units"
for unit in {tinty-theme,smart-lock}.{service,timer}; do
    ln -sfn "$dotfiles/systemd/$unit" "$units/$unit"
done

if "$systemctl" --user daemon-reload && "$systemctl" --user enable --now tinty-theme.timer; then
    echo 'tinty timer enabled'
else
    echo 'No systemd user session: run "systemctl --user enable --now tinty-theme.timer" later.' >&2
fi
