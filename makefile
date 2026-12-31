#!/usr/bin/make -sf

INTERACTIVE=true
REMOTE_USER ?= ${USER}
# where the uv installer puts it
export PATH := ${HOME}/.local/bin:${PATH}

default: \
	install-requirements \
	install-dependencies \
	install-dev-dependencies


.PHONY: check-playbook
check-playbook:
	uv run ansible-playbook \
		--ask-become-pass \
		--inventory inventories/dev.ini \
		--check \
		--user "${REMOTE_USER}" \
	./localhost.yml

.PHONY: deploy-ssh-key
deploy-ssh-key:
	uv run ansible-playbook \
		--ask-pass \
		--ask-become-pass \
		--inventory inventories/dev.ini \
		--tags "ssh" \
	./localhost.yml


.PHONY: install-requirements
install-requirements:
	command -v uv > /dev/null \
	|| curl \
		--fail \
		--show-error \
		--silent \
		--location \
	https://astral.sh/uv/install.sh \
	| sh

.PHONY: install-dependencies
install-dependencies:
	uv sync
	uv run ansible-galaxy install \
		--role-file requirements.yml

.PHONY: install-dev-dependencies
install-dev-dependencies:
	sudo apt-get install --yes \
		libssl-dev
		
.PHONY: lint-playbooks
lint-playbooks:
	uv run ansible-lint

.PHONY: test-ansible
test-ansible: export ANSIBLE_ENABLE_TASK_DEBUGGER = false
test-ansible: lint-playbooks lint
	! grep --recursive --line-number --extended-regexp '\b(apt_key|apt_repository):' roles
	uv run ansible-playbook --inventory inventories/dev.ini --syntax-check localhost.yml
	uv run ansible-playbook --inventory inventories/dev.ini tests/*.yml
	# A laptop without a user name is refused before any connection.
	uv run ansible-playbook laptops.yml --inventory inventories/laptops/hosts.yml \
		--limit malin --extra-vars ansible_user=CHANGE_ME 2>&1 \
	| grep 'Set ansible_user in'
		
.PHONY: test-locally
test-locally:
	uv run ansible-playbook \
		--ask-pass --ask-become-pass \
		--inventory inventories/tests \
		--user "${REMOTE_USER}" \
		-vv \
	./localhost.yml


configure:
	uv run ansible-playbook \
		localhost.yml \
		--inventory inventories/dev.ini \
		--vault-password-file=.secret.txt \
		--tags "${TAGS}"

# Basic roles		
ROLES_PATH := ./roles/configure_*
AVAILABLE_ROLES = $(notdir $(wildcard $(ROLES_PATH)))
TARGET_ROLES = $(subst _,-,$(AVAILABLE_ROLES)) 
.PHONY: $(TARGET_ROLES)
$(TARGET_ROLES):
	uv run ansible-playbook localhost.yml \
        --tags "$(subst configure-,,$@)" \
		--vault-password-file=.secret.txt
#	ansible-playbook ./roles/$(subst -,_,$@)/tasks/main.yml --ask-become-pass

# Specific roles
.PHONY: configure-shell-fish
configure-shell-fish:
	uv run ansible-playbook ./roles/configure_shells/tasks/main.yml \
		--ask-become-pass \
		--tags fish

.PHONY: configure-shell-zsh
configure-shell-zsh:
	uv run ansible-playbook ./roles/configure_shells/tasks/main.yml \
		--ask-become-pass \
		--tags zsh

include laptops.mk
