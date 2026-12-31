# Install, first setup and maintenance of the four laptops.
# Included by ./makefile. Start with `make help`.

THIS_HOST ?= $(shell uname -n)
HOST ?= $(THIS_HOST)
BECOME_FLAGS ?= --ask-become-pass
ARGS ?=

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
	@echo 'System ready. Log out and in to get the new login shell.'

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

# Quality
# Tags of localhost.yml that a container cannot run: snaps, hardware, a graphical
# session, and asdf, whose tasks call a command that is not on the path.
SKIPPED_TAGS ?= snap,fingerprint,login,offline,asdf

.PHONY: test-roles
test-roles: export ANSIBLE_ENABLE_TASK_DEBUGGER = false
test-roles: ## Really apply localhost.yml here: only for throwaway containers
	test -e .secret.yml || echo '{}' > .secret.yml
	uv run ansible-playbook localhost.yml --inventory inventories/dev.ini --connection local --skip-tags '$(SKIPPED_TAGS)' $(ARGS)
	fish --no-config --command 'string match --regex --quiet "version ([4-9]|\d{2,})\." "$$(fish --version)"'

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
