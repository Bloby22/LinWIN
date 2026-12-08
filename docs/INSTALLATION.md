# Installation

LinWIN 1.5.3 is an experimental Bash utility for Linux. Use an isolated test VM with disposable virtual storage until destructive disk handling has been validated on your target environment.

## Requirements

- Linux with Bash 4.4 or newer
- `parted`, `dosfstools`, `wimtools`, `rsync`, `util-linux` and `mount`
- Standard GNU core utilities and findutils
- A Windows ISO and a disposable virtual test disk

On Debian-based distributions, the release DEB declares the main package dependencies. Obtain packages from the repository's Releases page when available. Verify the archive or package against `SHA256SUMS` before installing.

The DEB installs the executable as `/usr/bin/linwin`. The portable archive contains `linwin.sh`, its helper files and the license.

Read [Safety](SAFETY.md) before running the utility. Installation and a successful build do not establish hardware compatibility or guarantee safe disk selection.
