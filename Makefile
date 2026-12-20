PREFIX ?= $(HOME)/.local

.PHONY: install uninstall test lint

install:
	PREFIX=$(PREFIX) ./install.sh

uninstall:
	PREFIX=$(PREFIX) ./install.sh --uninstall

test:
	bash tests/test.sh

lint:
	shellcheck run install.sh tests/test.sh completions/run.bash
