# Four laptops, one repository

| Laptop | System | Configured |
|---|---|---|
| `x1`, `t490` | x1 (Fedora 45), t490 (Ubuntu 26.10) | System packages, fish as login shell, Docker, SSH with keys only |
| `malin`, `mu` | Linux Mint | Firefox with uBlock Origin, SSH with keys only |

Ansible detects the distribution, so either personal laptop can run Ubuntu or Fedora.
Run `make help` for all targets. `HOST` defaults to the laptop you are on.

## Values to fill in

`inventories/laptops/host_vars/malin.yml`: set `ansible_user` to the account that can use `sudo`, and
check `ansible_host`. For `mu`, confirm that the `mu` account can use `sudo`.

## Set up a personal laptop

```sh
make install          # uv and Ansible (sudo)
make check            # dry run (sudo)
make apply            # apply (sudo)
```

Log out and in for the new login shell. Enroll fingerprints by hand, with `fprintd-enroll`.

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

## SSH access

`make apply` authorizes every key in `roles/deploy_ssh_keys/public_keys/`, then turns off password login.
Run `ssh-add` first: the key must open each account, or the run stops and password login stays on.
If keys stop working after the change, it is undone. `make apply HOST=mu ARGS='--tags ssh'` runs only this part.

`malin` and `mu` also get an `ansible` account (`ssh_admin_user`), with no password and with `sudo`.
The first run uses an existing account that has `sudo`. After it, set `ansible_user: ansible` in `host_vars`,
and the family account no longer needs `sudo`.

To let another laptop in, add its public key to that directory and apply again. Removing a file from it does not
remove the key from the laptops: delete it from `~/.ssh/authorized_keys` too.

## Maintenance

`make upgrade HOST=malin` upgrades the system packages of one laptop.

## Packages per distribution

`laptop_packages` in `inventories/laptops/group_vars/` has the names shared by all distributions under
`all`, and the others under `Debian` (Ubuntu and Mint) or `RedHat` (Fedora).

## Tests

| Command | Checks | Needs |
|---|---|---|
| `make test` | Inventory, packages, roles per laptop, `make` targets | fish and PyYAML |
| `make test-ansible` | Lint, playbook syntax, apt repositories | `make install` |

Neither uses `sudo` or changes a laptop. On each pull request, GitHub runs both, then applies the configuration
twice in Fedora, Ubuntu and Mint containers: the second time must change nothing.

The fish tests use [fishtape](https://github.com/jorgebucaran/fishtape). The first `make test` downloads it to `.cache/`,
so it does not have to be installed.

To add a test, create `tests/<subject>.test.fish` that starts by sourcing `tests/lib/helpers.fish`, or an Ansible
playbook `tests/<subject>.yml`. Both are found automatically.

## The older play

`localhost.yml` still targets the local machine and only supports Ubuntu and Mint.
Its apt repositories follow the installed release. For a new Mint major version, add its Ubuntu codename
to `mint_ubuntu_codenames` in `group_vars/all.yml`.
