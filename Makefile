.DEFAULT_GOAL := check

SHELL := /bin/bash -euo pipefail

STYLELINT := bun --silent stylelint --max-warnings 0
SHELL_FILES := $(wildcard scripts/*.sh)
PREVIEW_CLASSPATH := dependency:build-classpath -Dmdep.outputFile=target/preview-classpath.txt -DincludeScope=test
PORT ?= 8098

.PHONY: install-deps
install-deps:
	bun ci

.PHONY: lint
lint: lint-files
	./mvnw validate

.PHONY: lint-files
lint-files:
	bun fmt --check
	bun fmt --no-config --print-width=100 --check bunfig.toml
	$(STYLELINT) 'src/main/resources/**/*.css'
	shfmt -d $(SHELL_FILES)
	shellcheck $(SHELL_FILES)

.PHONY: lint-fix
lint-fix:
	$(STYLELINT) --fix 'src/main/resources/**/*.css'
	bun fmt
	bun fmt --no-config --print-width=100 bunfig.toml
	shfmt -w $(SHELL_FILES)
	./mvnw spotless:apply

.PHONY: check-repo
check-repo:
	lefthook validate
	actionlint

.PHONY: check-static
check-static: lint check-repo

.PHONY: check-static-fix
check-static-fix: lint-fix
	$(MAKE) check-static

.PHONY: check
check: lint-files check-repo
	./mvnw verify $(PREVIEW_CLASSPATH)
	bash scripts/check-preview.sh

.PHONY: check-fix
check-fix: lint-fix
	$(MAKE) check

.PHONY: test
test:
	./mvnw test

.PHONY: build
build:
	./mvnw package -DskipTests

.PHONY: preview
preview:
	./mvnw -q test-compile $(PREVIEW_CLASSPATH)
	bash scripts/preview.sh "$(PORT)"
