# Targets of laptops.mk. Dry runs only: nothing is installed or applied.
source (status dirname)/lib/helpers.fish

for target in install init check apply upgrade lint test
    @test "help lists $target" "$(run_make help | matches "  $target ")" = yes
end

for target in check apply upgrade
    @test "$target runs locally for this laptop" "$(run_make --dry-run $target | matches "--limit t490 --connection local")" = yes
    @test "$target targets the given laptop" "$(run_make --dry-run $target HOST=malin | matches "--limit malin")" = yes
    @test "$target uses SSH for another laptop" "$(run_make --dry-run $target HOST=malin | matches "--connection local")" = no
    @test "$target passes ARGS on" "$(run_make --dry-run $target ARGS="--tags docker" | matches "--tags docker")" = yes
end

@test "check changes nothing" "$(run_make --dry-run check | matches "--check --diff")" = yes
@test "apply is not a dry run" "$(run_make --dry-run apply | matches "--check")" = no
@test "apply does not upgrade" "$(run_make --dry-run apply | matches "--tags upgrade")" = no
@test "upgrade only upgrades" "$(run_make --dry-run upgrade | matches "--tags upgrade")" = yes

set --export HOST malin
@test "HOST from the environment does not change the tests" "$(run_make --dry-run apply | matches "--limit t490")" = yes
