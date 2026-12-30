# Restore Laptop with Ansible

## Usage

**Four laptops (x1, t490, malin, mu):** see [LAPTOPS.md](LAPTOPS.md) or run `make help`. The steps below are for the older `localhost.yml` play.

1. Copy your SSH public key to `roles/deploy_ssh_keys/public_keys/` (_e.g._ `foo.pub`)
1. Deploy the SSH keys:

      ```sh
      make deploy-ssh-key # might need ssh-copy-id first
      ```

1. Check the playbook

      ```sh
      make check-playbook
      ```

1. Create an **insecure file** to hold your vault password:

      ```sh
      touch .secret.txt && chmod u=rw,go= .secret.txt
      $EDITOR .secret.txt # add your vault password
      ```

1. Create a vault to hold your `sudo` password

      ```sh
      uv run ansible-vault encrypt_string \
            --vault-password-file=.secret.txt \
            --stdin-name 'ansible_sudo_pass' \
            --output .secret.yml
      ```

1. Run the playbook

      ```sh
      # specific tag(s)
      make configure TAGS="foo,bar"

      # Top-level tags for roles
      make configure-<TAB>
      ```

## Install

You can install everything you need with:

```sh
make  # install requirements, dependencies and dev-dependencies
```

This installs [uv](https://docs.astral.sh/uv/), which provides Ansible 15 and a matching Python (3.13 or later) in `.venv`. The `make` targets use it directly; prefix other commands with `uv run`.

To upgrade Ansible, change its version in `pyproject.toml`, then run:

```sh
uv lock --upgrade
make install-dependencies test-ansible
```

## Add an APT repository

Use the `apt_source` role, because `apt_key` and `apt_repository` are deprecated:

```yaml
- name: Add the GitHub CLI source
  import_role:
    name: apt_source
  vars:
    apt_source_name: github-cli
    apt_source_uri: https://cli.github.com/packages
    apt_source_suite: stable
    apt_source_key: https://cli.github.com/packages/githubcli-archive-keyring.gpg
```

For a PPA, give `apt_source_ppa: owner/name` instead of the URI and the suite.

## Debug a Task

Register your task's output with:

```diff
 - name: Foo
       shell: echo bar
+      register: result
```

Then add a debug task after:

```diff
+- name: Print return information from the previous task
+  ansible.builtin.debug:
+    var: result
```

## License

[MIT][MIT]

[MIT]: https://mit-license.org/
