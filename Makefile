EMACS ?= emacs
LOAD_PATH := -L .
CHECK_LOAD_PATH := $(LOAD_PATH) -l checkdoc

.PHONY: all check compile test checkdoc clean

all: check

check: compile test checkdoc

compile:
	$(EMACS) --batch -Q $(LOAD_PATH) -L test \
		--eval '(setq byte-compile-error-on-warn t)' \
		-f batch-byte-compile selectric-mode.el test/selectric-mode-test.el

test:
	$(EMACS) --batch -Q $(LOAD_PATH) -L test \
		-l test/selectric-mode-test.el \
		-f ert-run-tests-batch-and-exit

checkdoc:
	$(EMACS) --batch -Q $(CHECK_LOAD_PATH) \
		--eval '(checkdoc-file "selectric-mode.el")'

clean:
	rm -f selectric-mode.elc test/*.elc
