# Four laptops, one repository

| Laptop | System | Managed by |
|---|---|---|
| `x1`, `t490` | Ubuntu or Fedora | Ansible for the system, Nix + Home Manager for dotfiles and CLI tools |
| `malin`, `mu` | Linux Mint | Ansible only: Firefox with uBlock Origin |

Ansible detects the distribution, so either personal laptop can run Ubuntu or Fedora.
Run `make help` for all targets. `HOST` defaults to the laptop you are on.

## Values to fill in

| File | Value |
|---|---|
| `inventories/laptops/host_vars/malin.yml` and `mu.yml` | `ansible_user`: the account that can use `sudo`. Check `ansible_host` too. |
| `home/hosts/x1.nix` | The GPG key ID of `x1`. Until then its `~/.gitconfig.local` is left alone. |

## Set up a personal laptop

```sh
make install          # Ansible (sudo)
make check            # dry run (sudo)
make apply            # system packages, Docker, Nix, dotfiles checkout (sudo)
# log out, then log in: the login shell and the Nix group change
make home-check       # build the user environment, change nothing
make home             # activate it
make fish-plugins     # Fisher and the plugins in fish_plugins
```

`make home` renames any file it replaces to `<name>.before-nix`.
Fingerprints are enrolled by hand, with `fprintd-enroll`.

## Set up a family laptop

It needs an SSH server (`sudo apt install openssh-server`). Then, from `x1` or `t490`:

```sh
ssh-copy-id user@malin.local
make check HOST=malin
make apply HOST=malin
```

uBlock Origin is `normal_installed`: it comes preinstalled and
[can be disabled, but not removed](https://firefox-admin-docs.mozilla.org/reference/policies/extensionsettings/).
Every other Firefox setting stays free.

## Maintenance

| Goal | Command |
|---|---|
| Upgrade system packages | `make upgrade HOST=malin` |
| Upgrade CLI tools | `make update home`, then commit `flake.lock` |
| Undo the last `make home` | `make rollback` |
| Free disk space | `make clean` |

System packages have no rollback: only the Nix part does.

## Nix in short

- `flake.nix` names the sources. `flake.lock` pins their exact versions.
- `home/common.nix` lists what `x1` and `t490` share. `home/hosts/` holds the differences.
- To add a tool, find its name on [search.nixos.org](https://search.nixos.org/packages), add it to `packages`, and run `make home`.
- To try a tool without installing it: `nix shell nixpkgs#cowsay`.
- Dotfiles are links to `~/dotfiles`, so editing one needs no `make home`.

## One owner per file

Do not run `~/dotfiles/install.sh` on a laptop that uses `make home`: it replaces the links Home
Manager owns. The tmux shortcut `prefix + R` runs it too. If it happens, run `make home` again.

Not managed yet: the systemd timers of the dotfiles (tinty theme, smart lock), `thefuck` (no longer in
Nixpkgs), `asdf`, `atuin` and `icons-in-terminal`.

The older `localhost.yml` play still works on its own. It targets Ubuntu 23.04 and copies dotfiles
itself, so do not run its `dotfiles`, `shells`, `terminal`, `tmux` or `git` tags on these laptops.

## Nix and SELinux on Fedora

Keep SELinux enforcing. Two points are known, as of December 2026:

- [Red Hat bug 2416675](https://bugzilla.redhat.com/show_bug.cgi?id=2416675) is still open: systemd cannot
  read units stored in `/nix/store`. `home/common.nix` therefore defines no systemd unit, and graphical
  apps come from `dnf` or `apt`.
- [Fedora's instructions](https://src.fedoraproject.org/rpms/nix/blob/f44/f/README.md), which the
  `laptop_nix` role follows, enable `nix-daemon.service`. If it fails to start, look for the reason with
  `sudo ausearch -m avc -ts recent` before changing any SELinux setting.
