# Four laptops, one repository

| Laptop | System | Configured |
|---|---|---|
| `x1`, `t490` | x1 (Fedora 45), t490 (Ubuntu 26.10) | Ansible: system packages, fish as login shell, Docker, Nix. Home Manager: dotfiles, tmux, CLI tools |
| `malin`, `mu` | Linux Mint | Ansible: Firefox with uBlock Origin, SSH server |

Ansible detects the distribution, so either personal laptop can run Ubuntu or Fedora.
Run `make help` for all targets. `HOST` defaults to the laptop you are on.

## Values to fill in

`inventories/laptops/host_vars/malin.yml`: set `ansible_user` to the account that can use `sudo`, and
check `ansible_host`. For `mu`, confirm that the `mu` account can use `sudo`.

Before the first `make home` on `x1`, check that `git config --global user.signingkey` shows the key in
`home/hosts/x1.nix`: it replaces `~/.gitconfig.local`.

## Set up a personal laptop

```sh
make install          # uv and Ansible (sudo)
make check            # dry run (sudo)
make apply            # apply (sudo)
# log out and in: the login shell and the Nix group change
make home-check       # build the user environment, change nothing
make home             # activate it
make fish-plugins     # Fisher and the plugins in fish_plugins
```

`make home` renames the files it replaces to `<name>.before-nix`. The first run creates `flake.lock`, which
pins the versions: commit it, so both laptops get the same ones. Enroll fingerprints by hand, with `fprintd-enroll`.

## Set up a family laptop

It needs an SSH server (`sudo apt install openssh-server`). Then, from `x1` or `t490`:

```sh
ssh-copy-id user@malin.local
make check HOST=malin
make apply HOST=malin
```

uBlock Origin is `normal_installed`: it comes preinstalled and
[can be disabled, but not removed](https://firefox-admin-docs.mozilla.org/reference/policies/extensionsettings/).
Every other Firefox setting stays free. There are no parental controls.

## Maintenance

| Goal | Command |
|---|---|
| Upgrade the system packages of one laptop | `make upgrade HOST=malin` |
| Upgrade the CLI tools | `make update home`, then commit `flake.lock` |
| Undo the last `make home` | `make rollback` |
| Free disk space | `make clean` |

Only the Nix part can be rolled back.

## Dotfiles, tmux and scripts (Nix)

`home/common.nix` lists what `x1` and `t490` share, and `home/hosts/` what differs.

- **Dotfiles and tmux** are links to `~/dotfiles`, which links to `tmux-config`. Edits apply at once, without
  `make home`.
- **Fish functions** load from `~/dotfiles/includes/fish/functions`. `alacritty-dropdown.bash` and tmux's
  `toggle_mouse.sh` are also used from the checkouts.
- **Timers:** `home/link-timers.sh` links the tinty and smart-lock units, and enables tinty only, like
  `install.sh`. `make rollback` leaves them in place.
- **To add a tool**, find it on [search.nixos.org](https://search.nixos.org/packages), add it to `packages`,
  then run `make home`. To only try it: `nix shell nixpkgs#cowsay`.

This replaces `~/dotfiles/install.sh`. Do not run it on these laptops: it replaces the links. If it happens, run
`make home` again. tmux's `prefix + R` called it in older `tmux-config` checkouts, so run
`git -C ~/projets/ed8/tmux-config pull` once: Ansible never updates an existing clone.

`make home` does not delete what `install.sh` left in the home directory and nothing uses: `*.bak`, `README.md`,
`LICENSE-MIT.md`, `.gitmodules`, `.git-oss.gitconfig`, `kde/` and `stylerc/`. To use the KDE shortcuts and window
rule, import them from `~/dotfiles/kde` in System Settings.

Still installed by hand, although `config.fish` uses them: `thefuck` (no longer in Nixpkgs), `asdf`, `atuin` and
`icons-in-terminal`.

### SELinux on Fedora (`x1`)

Keep SELinux enforcing. Because of [Red Hat bug 2416675](https://bugzilla.redhat.com/show_bug.cgi?id=2416675),
systemd may not read units stored in `/nix/store`, so Home Manager's systemd support is off. If `nix-daemon` does
not start, look for the reason with `sudo ausearch -m avc -ts recent` before changing any setting.

## Packages per distribution

`laptop_packages` in `inventories/laptops/group_vars/` has the names shared by all distributions under
`all`, and the others under `Debian` (Ubuntu and Mint) or `RedHat` (Fedora).

## Tests

| Command | Checks | Needs |
|---|---|---|
| `make test` | Inventory, packages, roles per laptop, `make` targets | fish and PyYAML |
| `make test-ansible` | Lint, playbook syntax, apt repositories | `make install` |

Neither uses `sudo` or changes a laptop. On each pull request, GitHub runs both, then applies the configuration
twice in Fedora, Ubuntu and Mint containers: the second time must change nothing. It also builds the Nix part of
`x1` and `t490`, and activates it for a test user.

The fish tests use [fishtape](https://github.com/jorgebucaran/fishtape). The first `make test` downloads it to `.cache/`,
so it does not have to be installed.

To add a test, create `tests/<subject>.test.fish` that starts by sourcing `tests/lib/helpers.fish`, or an Ansible
playbook `tests/<subject>.yml`. Both are found automatically.

## The older play

`localhost.yml` still targets the local machine and only supports Ubuntu and Mint.
Do not run its `dotfiles`, `shells`, `terminal`, `tmux` or `git` tags on `x1` and `t490`: they copy the same files.
Its apt repositories follow the installed release. For a new Mint major version, add its Ubuntu codename
to `mint_ubuntu_codenames` in `group_vars/all.yml`.
