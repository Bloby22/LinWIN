# Troubleshooting

## Illegal option -o pipefail

LinWIN requires Bash, not POSIX sh. Check the script syntax with bash -n linwin.sh.

## Missing dependencies

Check the requirements in [Installation](INSTALLATION.md). Package names vary by distribution.

## No eligible USB device

The current filter rejects some devices based on type, read-only status, transport, removable flag and mount state. Do not bypass these checks to force a disk to appear.

## ISO or copy failure

An unreadable ISO, missing installation image, oversized ESD or insufficient space can cause failure. Disk preparation may already have occurred. Stop testing and inspect the error in the isolated VM.

## Release not visible

The release workflow creates drafts. Repository maintainers can review them in GitHub Releases. A draft is not a public release.

Report reproducible issues with sanitized logs and the LinWIN version.
