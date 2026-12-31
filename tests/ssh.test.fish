# SSH access of the laptops, read without Ansible.
source (status dirname)/lib/helpers.fish

set role roles/laptop_ssh
set tasks $role/tasks/main.yml

@test "every laptop gets the SSH role" "$(query laptops.yml "[p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == 'laptop_ssh']")" = "['all']"
@test "the SSH role runs after the other roles" "$(query laptops.yml "[r['role'] for p in d for r in p.get('roles', [])][-1]")" = laptop_ssh

# Keys
for key in roles/deploy_ssh_keys/public_keys/*.pub
    @test "$key is a public key" (ssh-keygen -l -f $key >/dev/null 2>&1) $status -eq 0
end
@test "one key per laptop you work from" (count roles/deploy_ssh_keys/public_keys/*.pub) -eq 2

# Lockout: no password login is removed before a key login has worked, and it comes back when keys stop working.
@test "a key login is tried before passwords are turned off" "$(query $tasks "next(i for i, t in enumerate(d) if t.get('ansible.builtin.import_tasks') == 'log_in.yml') < next(i for i, t in enumerate(d) if 'block' in t)")" = True
@test "only the guarded block changes the SSH server" "$(query $tasks "any('sshd_config.d' in str(t) for t in d if 'block' not in t)")" = False
@test "a key login is tried again afterwards" "$(query $tasks "[t.get('ansible.builtin.import_tasks') for t in next(t for t in d if 'block' in t)['block']][-1]")" = log_in.yml
@test "the change is undone when that fails" "$(query $tasks "next(t for t in d if 'block' in t)['rescue'][0]['ansible.builtin.file']['state']")" = absent
@test "the login test uses only the key" "$(query $role/tasks/log_in.yml "all(o in d[0]['ansible.builtin.command']['argv'] for o in ('BatchMode=yes', 'PreferredAuthentications=publickey', 'ControlPath=none'))")" = True

# Server settings
for setting in "PasswordAuthentication no" "KbdInteractiveAuthentication no" "PermitRootLogin no"
    @test "the SSH server has $setting" (grep --quiet --line-regexp "$setting" $role/files/00-key-only.conf) $status -eq 0
end

# Accounts
@test "the family laptops have a dedicated account" "$(query inventories/laptops/group_vars/family.yml "d['ssh_admin_user']")" = ansible
@test "the personal laptops do not" "$(query inventories/laptops/group_vars/personal.yml "'ssh_admin_user' in d")" = False
@test "a local run tests the login on this laptop" "$(run_make --dry-run apply | matches "ssh_login_address=127.0.0.1")" = yes
@test "a remote run tests the login on the other laptop" "$(run_make --dry-run apply HOST=mu | matches "ssh_login_address")" = no
