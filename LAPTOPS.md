# Four laptops, one repository

| Laptop | System | Configured |
|---|---|---|
| `x1`, `t490` | x1 (Fedora 45), t490 (Ubuntu 26.10) | System packages, fish as login shell, Docker |
| `malin`, `mu` | Linux Mint | Firefox with uBlock Origin, SSH server |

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

`make test-roles` applies roles of `localhost.yml` for real, so run it only in a throwaway container, as GitHub does.

The other two do not use `sudo` or change a laptop. On each pull request, GitHub runs both, then applies the configuration
twice in Fedora, Ubuntu and Mint containers: the second time must change nothing.

The fish tests use [fishtape](https://github.com/jorgebucaran/fishtape). The first `make test` downloads it to `.cache/`,
so it does not have to be installed.

To add a test, create `tests/<subject>.test.fish` that starts by sourcing `tests/lib/helpers.fish`, or an Ansible
playbook `tests/<subject>.yml`. Both are found automatically.

## The older play

`localhost.yml` still targets the local machine and supports Ubuntu, Mint and Fedora.
Packages whose name differs are listed per distribution family in the `vars` of their role.
Its apt repositories follow the installed release. For a new Mint major version, add its Ubuntu codename
to `mint_ubuntu_codenames` in `group_vars/all.yml`.
