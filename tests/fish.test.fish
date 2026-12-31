# fish 4, from the configure_shells role.
source (status dirname)/lib/helpers.fish

set role roles/configure_shells/tasks/fish.yml
set ppa "[t['vars'] for t in d[0]['block'] if 'apt_source_ppa' in t.get('vars', {})][0]"
set plugins "[p for t in d[0]['block'] for p in t.get('vars', {}).get('fish_plugins', [])]"

@test "Ubuntu and Mint get fish 4" "$(query $role "$ppa"'["apt_source_ppa"]')" = fish-shell/release-4
@test "the fish 3 repository is removed" "$(query $role "'ppa_launchpadcontent_net_fish_shell_release_3_ubuntu.list' in $ppa"'["apt_source_replaced_files"]')" = True
@test "Fedora does not use the PPA" "$(query $role "[t['when'] for t in d[0]['block'] if 'apt_source_ppa' in t.get('vars', {})][0]")" = "ansible_facts['os_family'] == 'Debian'"
@test "fish is installed with the package manager of the distribution" "$(query $role "[k for t in d[0]['block'] if t['name'] == 'Install Fish Shell' for k in t if k != 'name']")" = "['ansible.builtin.package']"
@test "plugins that fisher refuses are gone" "$(query $role "'barnybug/docker-fish-completion' in $plugins")" = False
