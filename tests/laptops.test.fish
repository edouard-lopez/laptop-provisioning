#!/usr/bin/env fish
# Inventory, playbook and files of the four laptops, read without Ansible.
source (status dirname)/lib/helpers.fish

set inventory inventories/laptops
set hosts $inventory/hosts.yml

# Inventory
check "personal laptops" (query $hosts "' '.join(sorted(d['personal']['hosts']))") "t490 x1"
check "family laptops" (query $hosts "' '.join(sorted(d['family']['hosts']))") "malin mu"
check "SSH never starts fish instead of Ansible's commands" (query $inventory/group_vars/all.yml "'RemoteCommand=none' in d['ansible_ssh_extra_args']") True
check "modules use the system Python, which has the apt and dnf bindings" (query $inventory/group_vars/all.yml "d['ansible_python_interpreter']") /usr/bin/python3

# Packages
set families "' '.join(sorted(key for key, names in d['laptop_packages'].items() if names))"
check "personal laptops have packages for Ubuntu and Fedora" (query $inventory/group_vars/personal.yml $families) "Debian RedHat all"
check "family laptops have packages for Mint" (query $inventory/group_vars/family.yml $families) "Debian all"
for group in personal family
    check "$group packages are listed once per distribution" \
        (query $inventory/group_vars/$group.yml "[n for k, names in d['laptop_packages'].items() if k != 'all' for n in names if n in d['laptop_packages']['all']]") "[]"
end
check "the login shell is installed" (query $inventory/group_vars/personal.yml "d['login_shell'].split('/')[-1] in d['laptop_packages']['all']") True
check "Docker has tasks for Ubuntu and Fedora" (query roles/laptop_docker/tasks/main.yml "sorted(k.split('.')[-1] for t in d for k in t if k in ('ansible.builtin.apt', 'ansible.builtin.dnf'))") "['apt', 'dnf']"

# Playbook
function groups_of --description "Print the groups that get a role" --argument-names role
    query laptops.yml "' '.join(p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == '$role')"
end
check "every laptop gets the packages" (groups_of laptop_packages) all
check "only personal laptops get Docker" (groups_of laptop_docker) personal
check "only family laptops get the Firefox policy" (groups_of laptop_firefox) family
check "packages are upgraded only on request" (query laptops.yml "[p['tags'] for p in d if p['name'] == 'Upgrade system packages']") "[['never', 'upgrade']]"

# Firefox
set ublock "d['policies']['ExtensionSettings']['uBlock0@raymondhill.net']['installation_mode']"
check "uBlock Origin can be disabled by the user" (query roles/laptop_firefox/files/policies.json $ublock) normal_installed

finish
