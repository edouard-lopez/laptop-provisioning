# Shared by the tests/*.test.fish files:
#   source (status dirname)/lib/helpers.fish
#   check "name" actual expected
#   finish
cd (status dirname)/../..
set --global failures 0

function check --description "Report whether the actual value is the expected one" --argument-names name actual expected
    if test "$actual" = "$expected"
        echo "ok - $name"
    else
        echo "not ok - $name: expected '$expected', got '$actual'"
        set --global failures (math $failures + 1)
    end
end

function finish --description "Exit with an error if a check failed"
    test $failures -eq 0
    exit $status
end

function run_make --description "Run make as if on t490, ignoring the caller's settings"
    env --unset=HOST --unset=ARGS --unset=BECOME_FLAGS --unset=MAKEFLAGS --unset=MAKELEVEL \
        make --no-print-directory THIS_HOST=t490 $argv 2>&1
end

function query --description "Print the result of a Python expression on a parsed YAML or JSON file, named d" --argument-names file expression
    python3 -c 'import sys, yaml; d = yaml.safe_load(open(sys.argv[1])); print(eval(sys.argv[2]))' $file $expression
end

function matches --description "Print yes when stdin contains the text, or no" --argument-names text
    read --null --local input
    string match --quiet -- "*$text*" "$input"; and echo yes; or echo no
end
