# The laptop_obsidian role, read without Ansible.
source (status dirname)/lib/helpers.fish

set tasks roles/laptop_obsidian/tasks/main.yml

@test "only personal laptops get Obsidian" "$(query laptops.yml "' '.join(p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == 'laptop_obsidian')")" = personal
@test "Obsidian comes from Flathub" "$(query $tasks "[(m['name'], m['remote']) for t in d for m in [t.get('community.general.flatpak')] if m]")" = "[('md.obsidian.Obsidian', 'flathub')]"
@test "Flathub is enabled, even where Fedora has it disabled" "$(query $tasks "[t['community.general.flatpak_remote']['enabled'] for t in d if 'community.general.flatpak_remote' in t]")" = "[True]"
@test "a dry run works before Flatpak is installed" "$(query $tasks "[t['when'] for t in d if any('community.general.flatpak' in k for k in t)]")" = "['laptop_obsidian_flatpak.stat.exists or not ansible_check_mode', 'laptop_obsidian_flatpak.stat.exists or not ansible_check_mode']"
@test "make upgrade upgrades Obsidian on personal laptops" "$(query laptops.yml "[(t['community.general.flatpak']['state'], t['when']) for p in d if p['name'] == 'Upgrade system packages' for t in p['tasks'] if 'community.general.flatpak' in t]")" = "[('latest', \"inventory_hostname in groups['personal']\")]"
