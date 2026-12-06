# Perl diagnostics

Experimental read-only helpers for LinWIN. These are not integrated into the destructive Bash workflow and do not certify a disk as safe. ISO inspection checks file readability and size only, not ISO contents. Device diagnostics report limited inventory warnings, not permission to erase a disk.

Run unit tests from the repository root with `prove -Ilib/perl tests/perl/*.t`. Perl and its standard modules are required for these optional helpers.

## Version 1.3.0

Run `linwin --diagnostics` (installed package) or `bash linwin.sh --diagnostics` (source tree). This read-only command does not require root. Perl helpers are included in the DEB and portable archive. Diagnostics are not an authorization to format a disk; the destructive workflow retains its existing Bash checks.
