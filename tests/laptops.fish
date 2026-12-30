#!/usr/bin/env fish
# Tests without sudo, Ansible or Nix. Run with: make test

cd (status dirname)/..
set --global failures 0

function check --description "Report whether the actual value is the expected one" --argument-names name actual expected
    if test "$actual" = "$expected"
        echo "ok - $name"
    else
        echo "not ok - $name: expected '$expected', got '$actual'"
        set --global failures (math $failures + 1)
    end
end

function run_make --description "Run make as if on t490"
    make --no-print-directory THIS_HOST=t490 $argv 2>&1
end

function query --description "Print the result of a Python expression on a parsed YAML or JSON file" --argument-names file expression
    python3 -c 'import sys, yaml; d = yaml.safe_load(open(sys.argv[1])); print(eval(sys.argv[2]))' $file $expression
end

function matches --description "Print yes when stdin contains the text" --argument-names text
    read --null --local input
    string match --quiet -- "*$text*" "$input"; and echo yes; or echo no
end

# Makefile
for target in install init check apply home update upgrade rollback clean
    check "help lists $target" (run_make help | matches "  $target ") yes
end
check "this laptop is configured locally" (run_make --dry-run apply | matches "--limit t490 --connection local") yes
check "other laptops are configured over SSH" (run_make --dry-run apply HOST=malin | matches "--connection local") no
check "check never applies changes" (run_make --dry-run check | matches "--check --diff") yes
check "home keeps replaced files" (run_make --dry-run home | matches "-b before-nix") yes
check "home refuses another laptop" (run_make home HOST=x1 | matches "Run this target on x1 itself") yes
check "home refuses a family laptop" (run_make home THIS_HOST=malin HOST=malin | matches "malin has no Nix configuration") yes

# Inventory and playbook
set hosts inventories/laptops/hosts.yml
check "personal laptops" (query $hosts "' '.join(sorted(d['personal']['hosts']))") "t490 x1"
check "family laptops" (query $hosts "' '.join(sorted(d['family']['hosts']))") "malin mu"
check "only personal laptops get Nix" (query laptops.yml "[p['hosts'] for p in d for r in p.get('roles', []) if r['role'] == 'laptop_nix']") "['personal']"

# Firefox
set ublock "d['policies']['ExtensionSettings']['uBlock0@raymondhill.net']['installation_mode']"
check "uBlock Origin can be disabled by the user" (query roles/laptop_firefox/files/policies.json $ublock) normal_installed

# Nix
for host in (query $hosts "'\n'.join(d['personal']['hosts'])")
    check "$host has a Nix file" (test -f home/hosts/$host.nix; and echo yes; or echo no) yes
end

test $failures -eq 0
