.PHONY: check test

check:
	bash -n linwin.sh
	shellcheck --severity=warning linwin.sh

test: check
	bash tests/test_safety.sh
	bash tests/test_dependencies.sh
	bash tests/test_localization.sh
	prove -Ilib/perl tests/perl/*.t
	bash linwin.sh --version | grep -Fx 1.3.0
	bash linwin.sh --diagnostics | perl -MJSON::PP -0777 -ne 'die "Invalid diagnostic report" unless decode_json($$_)->{diagnostic_only}'
