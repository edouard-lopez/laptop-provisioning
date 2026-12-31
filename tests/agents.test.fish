# Instructions for coding agents, from github.com/edouard-lopez/agents.
source (status dirname)/lib/helpers.fish

@test "only personal laptops get the agents instructions" "$(query laptops.yml "' '.join(p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == 'laptop_agents')")" = personal
@test "an existing clone is never updated" "$(query roles/laptop_agents/tasks/main.yml "[(t['ansible.builtin.git']['repo'], t['ansible.builtin.git']['update']) for t in d if 'ansible.builtin.git' in t]")" = "[('https://github.com/edouard-lopez/agents.git', False)]"
@test "x1 and t490 link the instructions" "$(matches ./agents.nix <home/common.nix)" = yes

set clone (query inventories/laptops/group_vars/personal.yml "d['projects_dir']")/agents
@test "Nix links to the clone that Ansible makes" "$(test -e home/agents.nix; and matches "$clone" <home/agents.nix; or echo no)" = yes
