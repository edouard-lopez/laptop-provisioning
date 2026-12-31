# Shared by the tests/*.test.fish files:
#   source (status dirname)/lib/helpers.fish
cd (status dirname)/../..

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
