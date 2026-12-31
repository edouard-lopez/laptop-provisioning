# Install, first setup and maintenance of the four laptops.
# Included by ./makefile. Start with `make help`.

THIS_HOST ?= $(shell uname -n)
HOST ?= $(THIS_HOST)
BECOME_FLAGS ?= --ask-become-pass
ARGS ?=

NIX := nix --extra-experimental-features 'nix-command flakes'
HOME_MANAGER := $(NIX) run .\#home-manager --
LOCAL_FLAG := $(if $(filter $(HOST),$(THIS_HOST)),--connection local)
PLAYBOOK = uv run ansible-playbook laptops.yml \
	--inventory inventories/laptops/hosts.yml \
	--limit $(HOST) $(LOCAL_FLAG) $(BECOME_FLAGS)

.PHONY: help
help: ## Show this help
	@printf 'Usage: make <target> [HOST=x1|t490|malin|mu]   (HOST defaults to this laptop: %s)\n\n' '$(THIS_HOST)'
	@sed -n 's/^\([a-z-]*\):.*## \(.*\)/\1|\2/p' laptops.mk | while IFS='|' read -r target text; do printf '  %-14s %s\n' "$$target" "$$text"; done

# First setup
.PHONY: install
install: install-python-bindings install-requirements install-dependencies ## Install Ansible on this laptop (sudo)

# Ansible needs them to manage packages, and cannot install them itself in a dry run.
.PHONY: install-python-bindings
install-python-bindings:
	@if command -v dnf >/dev/null; then sudo dnf install --assumeyes curl git python3-libdnf5; \
	else sudo apt-get update && sudo apt-get install --yes curl git python3-apt; fi

.PHONY: init
init: install apply ## First setup of HOST: install Ansible here, then apply (sudo)
	@echo 'System ready. Log out and in. Then, on x1 and t490, run "make home fish-plugins".'

# Maintenance
.PHONY: check
check: ## Show what apply would change on HOST, without changing it (sudo)
	$(PLAYBOOK) --check --diff $(ARGS)

.PHONY: apply
apply: ## Apply the system configuration to HOST (sudo)
	$(PLAYBOOK) $(ARGS)

.PHONY: upgrade
upgrade: ## Upgrade the system packages of HOST (sudo)
	$(PLAYBOOK) --tags upgrade $(ARGS)

# User environment of x1 and t490 (Nix)
.PHONY: only-personal
only-personal:
	@test '$(HOST)' = '$(THIS_HOST)' || { echo 'Run this target on $(HOST) itself.' >&2; exit 1; }
	@test -f 'home/hosts/$(HOST).nix' || { echo '$(HOST) has no Nix configuration.' >&2; exit 1; }

.PHONY: home-check
home-check: only-personal ## Build the user environment without activating it
	$(HOME_MANAGER) build --no-out-link --flake .#$(HOST)

.PHONY: home
home: only-personal ## Activate the user environment: dotfiles, tmux, CLI tools
	$(HOME_MANAGER) switch --flake .#$(HOST) -b before-nix

.PHONY: fish-plugins
fish-plugins: ## Install the fish plugins listed in fish_plugins
	fish --command 'curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source; and fisher update'

.PHONY: update
update: only-personal ## Update the versions pinned in flake.lock
	$(NIX) flake update

.PHONY: rollback
rollback: only-personal ## Return to the previous user environment
	$(HOME_MANAGER) switch --rollback

.PHONY: clean
clean: only-personal ## Delete user environments older than 30 days
	$(HOME_MANAGER) expire-generations '-30 days'
	$(NIX) store gc

# Quality
# https://github.com/jorgebucaran/fishtape, version 4.1.1
FISHTAPE_COMMIT := 1ded81c64b18ee825e244159fb7df1b0c2c23d7d
FISHTAPE := .cache/fishtape-$(FISHTAPE_COMMIT).fish
$(FISHTAPE):
	@mkdir -p $(@D)
	@curl --fail --silent --show-error --location --output $@ \
		https://raw.githubusercontent.com/jorgebucaran/fishtape/$(FISHTAPE_COMMIT)/functions/fishtape.fish

.PHONY: test
test: $(FISHTAPE) ## Run the tests that need no Ansible (no sudo, no changes)
	@fish --no-config --command 'source $(FISHTAPE); fishtape tests/*.test.fish'

.PHONY: lint
lint: ## Check the syntax of the playbook
	uv run ansible-playbook laptops.yml --inventory inventories/laptops/hosts.yml --syntax-check
