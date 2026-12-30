# Install, first setup and maintenance of the four laptops.
# Included by ./makefile. Start with `make help`.

THIS_HOST ?= $(shell uname -n)
HOST ?= $(THIS_HOST)
BECOME_FLAGS ?= --ask-become-pass
ARGS ?=

NIX := nix --extra-experimental-features 'nix-command flakes'
HOME_MANAGER := $(NIX) run .\#home-manager --
LOCAL_FLAG := $(if $(filter $(HOST),$(THIS_HOST)),--connection local)
PLAYBOOK = ansible-playbook laptops.yml \
	--inventory inventories/laptops/hosts.yml \
	--limit $(HOST) $(LOCAL_FLAG) $(BECOME_FLAGS)

.PHONY: help
help: ## Show this help
	@printf 'Usage: make <target> [HOST=x1|t490|malin|mu]   (HOST defaults to this laptop: %s)\n\n' '$(THIS_HOST)'
	@sed -n 's/^\([a-z-]*\):.*## \(.*\)/\1|\2/p' laptops.mk | while IFS='|' read -r target text; do printf '  %-14s %s\n' "$$target" "$$text"; done

# First setup
.PHONY: install
install: ## Install Ansible on this laptop (sudo)
	@if command -v ansible-playbook >/dev/null; then echo 'Ansible is already installed'; \
	elif command -v dnf >/dev/null; then sudo dnf install ansible-core git; \
	else sudo apt-get update && sudo apt-get install ansible-core git; fi

.PHONY: init
init: install apply ## First setup of HOST: install Ansible here, then apply (sudo)
	@echo 'System ready. On x1 and t490: log out, log in, then run "make home fish-plugins".'

.PHONY: fish-plugins
fish-plugins: ## Install the fish plugins listed in fish_plugins
	fish --command 'curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source; and fisher update'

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

.PHONY: only-personal
only-personal:
	@case '$(HOST)' in \
		'$(THIS_HOST)') ;; \
		*) echo 'Run this target on $(HOST) itself.' >&2; exit 1;; \
	esac
	@test -f 'home/hosts/$(HOST).nix' || { echo '$(HOST) has no Nix configuration.' >&2; exit 1; }

.PHONY: home-check
home-check: only-personal ## Build the user environment without activating it
	$(HOME_MANAGER) build --no-out-link --flake .#$(HOST)

.PHONY: home
home: only-personal ## Activate the user environment (x1 and t490)
	$(HOME_MANAGER) switch --flake .#$(HOST) -b before-nix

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
.PHONY: test
test: ## Run the tests (no sudo, no changes)
	fish --no-config tests/laptops.fish

.PHONY: lint
lint: ## Check the syntax of the playbook, and the flake when Nix is installed
	ansible-playbook laptops.yml --inventory inventories/laptops/hosts.yml --syntax-check
	@if command -v nix >/dev/null; then $(NIX) flake check; else echo 'Nix is not installed: flake not checked'; fi
