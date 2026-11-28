.PHONY: check test

check:
	bash -n linwin.sh
	shellcheck --severity=warning linwin.sh

test: check
	bash tests/test_safety.sh
	bash tests/test_dependencies.sh
	bash tests/test_localization.sh
	prove -Ilib/perl tests/perl/*.t
