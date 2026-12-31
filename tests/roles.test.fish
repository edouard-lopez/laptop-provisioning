# Roles of localhost.yml: the same tasks on Ubuntu, Mint and Fedora.
source (status dirname)/lib/helpers.fish

@test "packages are installed through the package manager of the distribution" "$(grep --recursive --line-number --extended-regexp '^\s*(ansible\.builtin\.)?apt:' roles/configure_*)" = ""

for file in (grep --files-with-matches --recursive RedHat: roles/*/vars)
    set lists "[sorted(names) for key, names in d.items() if isinstance(names, dict)]"
    @test "$file names the packages of both families" "$(query $file "all(families == ['Debian', 'RedHat'] for families in $lists)")" = True
end
