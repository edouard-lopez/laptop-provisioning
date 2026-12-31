# Nix and dotfiles parts of x1 and t490, tested without Nix.
source (status dirname)/lib/helpers.fish

set hosts inventories/laptops/hosts.yml

function exists --description "Print yes when the path exists, or no" --argument-names path
    test -e $path; and echo yes; or echo no
end

# Playbook
function groups_of --description "Print the groups that get a role" --argument-names role
    query laptops.yml "' '.join(p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == '$role')"
end
for role in laptop_nix laptop_dotfiles
    @test "only personal laptops get $role" "$(groups_of $role)" = personal
end
@test "Nix has tasks for Ubuntu and Fedora" "$(query roles/laptop_nix/tasks/main.yml "sorted(k.split('.')[-1] for t in d for k in t if k in ('ansible.builtin.apt', 'ansible.builtin.dnf'))")" = "['apt', 'dnf']"
@test "the Nix daemon can be skipped in containers" "$(query roles/laptop_nix/tasks/main.yml "[t.get('tags') for t in d if 'ansible.builtin.systemd_service' in t]")" = "['service']"
@test "existing clones are never updated" "$(query roles/laptop_dotfiles/tasks/main.yml "{t['ansible.builtin.git']['update'] for t in d if 'ansible.builtin.git' in t}")" = "{False}"
set tpm_task "next(t for t in d if 'tpm' in t.get('ansible.builtin.git', {}).get('repo', ''))"
@test "the tmux plugin manager is also added to existing dotfiles" "$(query roles/laptop_dotfiles/tasks/main.yml "$tpm_task.get('when')")" = None
@test "the tmux plugin manager goes where ~/.tmux leads" "$(query roles/laptop_dotfiles/tasks/main.yml "$tpm_task.get('ansible.builtin.git').get('dest')" | matches "/dotfiles/.tmux/.tmux/plugins/tpm")" = yes

# Home Manager
for file in .http-cheatsheet.md AGENTS.md
    @test "$file is linked, like install.sh did" "$(matches "\"$file\"" <home/common.nix)" = yes
end
for host in (query $hosts "'\n'.join(d['personal']['hosts'])")
    @test "$host has a Nix file" "$(exists home/hosts/$host.nix)" = yes
    @test "$host selects one signing subkey" "$(string match --regex --groups-only 'gitSigningKey = "[0-9A-F]{16}(!)";' <home/hosts/$host.nix)" = !
end

# make targets
for target in home-check home fish-plugins update rollback clean
    @test "help lists $target" "$(run_make help | matches "  $target ")" = yes
end
@test "home builds this laptop" "$(run_make --dry-run home | matches "--flake .#t490")" = yes
@test "home keeps the files it replaces" "$(run_make --dry-run home | matches "-b before-nix")" = yes
@test "home-check does not activate" "$(run_make --dry-run home-check | matches " switch ")" = no
@test "home refuses another laptop" "$(run_make home HOST=x1 | matches "Run this target on x1 itself")" = yes
@test "home refuses a family laptop" "$(run_make home THIS_HOST=malin HOST=malin | matches "malin has no Nix configuration")" = yes

# The next tests use a throwaway home directory.
set sandbox (mktemp --directory)
set dotfiles $sandbox/dotfiles
mkdir -p $dotfiles/systemd $dotfiles/includes/fish/functions $sandbox/.config/fish/{conf.d,functions}
touch $dotfiles/systemd/{tinty-theme,smart-lock}.{service,timer}

# Fish functions
echo 'function greet; echo dotfiles; end' >$dotfiles/includes/fish/functions/greet.fish
echo 'function greet; echo old copy; end' >$sandbox/.config/fish/functions/greet.fish
cp home/fish/dotfiles.fish $sandbox/.config/fish/conf.d/ 2>/dev/null
@test "fish functions come from ~/dotfiles, before older copies" "$(env HOME=$sandbox XDG_CONFIG_HOME=$sandbox/.config XDG_DATA_HOME=$sandbox/.local/share fish -c greet)" = dotfiles

# systemd timers
set units $sandbox/.config/systemd/user
printf '#!/bin/sh\necho "$*" >>"%s/systemctl.log"\n' $sandbox >$sandbox/systemctl
chmod +x $sandbox/systemctl
env HOME=$sandbox SYSTEMCTL=$sandbox/systemctl bash home/link-timers.sh $dotfiles
for unit in tinty-theme.{service,timer} smart-lock.{service,timer}
    @test "$unit links to ~/dotfiles, not to the Nix store" "$(readlink $units/$unit; or echo missing)" = $dotfiles/systemd/$unit
end
@test "only the tinty timer is enabled" "$(string match --entire enable <$sandbox/systemctl.log; or echo none)" = "--user enable --now tinty-theme.timer"
env HOME=$sandbox SYSTEMCTL=false bash home/link-timers.sh $dotfiles 2>/dev/null
@test "a missing systemd session does not stop make home" $status -eq 0
