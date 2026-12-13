# Linwin

![Version](https://img.shields.io/badge/version-1.6.0-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Platform](https://img.shields.io/badge/platform-Linux-orange)
![Language](https://img.shields.io/badge/language-Bash-lightgrey)
![Status](https://img.shields.io/badge/status-development-yellow)
[![Build](https://github.com/Bloby22/LinWIN/actions/workflows/build.yml/badge.svg)](https://github.com/Bloby22/LinWIN/actions/workflows/build.yml)

## Overview

Linwin is a lightweight, multilingual, open-source
command-line utility for creating bootable Windows
installation USB drives on Linux.

Linwin is written entirely in Bash and does not
require a graphical interface.

## Features

- Interactive command-line interface
- Automatic Windows ISO discovery
- Manual ISO selection
- Download Windows ISO directly from an HTTPS URL (requires `curl`)
- USB device detection
- Device safety checks (root ancestry, mounts, holders and selected storage signatures)
- Conservative refusal to select target disks when the root filesystem is Btrfs
- Destructive operation confirmation (type the confirmation word and device name)
- GPT partition table support
- FAT32 filesystem support
- UEFI boot support
- Automatic splitting of large `install.wim` files (over 4,294,967,295 bytes, into 3800 MiB parts)
- `install.esd` support; oversized ESD files are rejected
- SHA-256 ISO verification with `--sha256`
- Verified ISO copy, stored in `/var/tmp` when possible, with a free-space check before copying
- Copy verification after writing
- `--dry-run` mode: check the ISO and target, then stop before formatting or copying to the target USB
- `--diagnostics` mode: read-only JSON device inventory, no root needed
- `--help` and `--version`
- Single-instance lock
- Audit log in `/var/log/linwin.log`
- Temporary file and mount cleanup
- Debian installation packages
- Portable compressed archives
- Automated GitHub Actions builds
- SHA-256 package checksums

## Supported Languages

| Language | Code |
|----------|------|
| English  | EN   |
| Czech    | CZ   |
| Slovak   | SK   |
| Polish   | PL   |
| German   | DE   |

## Compatibility

### Linux distributions

Target distributions include:

- Debian
- Ubuntu
- Linux Mint
- Arch Linux
- Fedora

### Windows installation media

- Windows 10
- Windows 11

Linwin currently targets UEFI-based computers.

Legacy BIOS boot is not supported.

Compatibility has not yet been fully tested.

## Requirements

- Bash 4.4 or newer
- Root privileges (except `--diagnostics`)
- Windows ISO image
- USB flash drive, at least 8 GB and larger than the ISO plus 272 MB
- parted
- dosfstools
- wimlib (`wimtools` on Debian/Ubuntu)
- rsync
- util-linux
- mount
- perl (for `--diagnostics`)

## Installation

### Debian, Ubuntu and Linux Mint

Download the DEB package when available from
[GitHub Releases](https://github.com/Bloby22/LinWIN/releases).

```bash
sudo apt install ./linwin_1.6.0_amd64.deb
```

### Portable TAR.GZ package

```bash
tar -xzf linwin-1.6.0.tar.gz
cd linwin-1.6.0
```

### Install dependencies

Debian, Ubuntu and Linux Mint:

```bash
sudo apt update
sudo apt install bash parted dosfstools wimtools rsync util-linux mount perl
```

Arch Linux:

```bash
sudo pacman -S --needed bash parted dosfstools wimlib rsync util-linux perl
```

Fedora:

```bash
sudo dnf install bash parted dosfstools wimlib-utils rsync util-linux perl
```

### From source

```bash
git clone https://github.com/Bloby22/LinWIN.git
cd LinWIN
chmod +x linwin.sh
```

## Usage

The installed utility can be launched with:

```bash
sudo linwin
```

The portable version can be launched with:

```bash
sudo bash linwin.sh
```

Linwin provides an interactive interface for
language selection, ISO selection, USB device
selection and installation media creation.

### Command-line options

```bash
sudo linwin [--dry-run] [--sha256 HASH]
sudo linwin --help
sudo linwin --version
linwin.sh --diagnostics
```

- `--dry-run` — run ISO and target checks, then stop before formatting or copying to the target USB. Temporary ISO copies, mount directories and log entries may still be created.
- `--sha256 HASH` — abort unless the ISO has exactly this SHA-256.
- `--help` — print usage and exit.
- `--version` — print the version and exit.
- `--diagnostics` — print a read-only JSON device inventory; no root needed.

`LINWIN_MAX_GIB` sets the largest USB disk offered as a target (default 128).

## Safety Warning

> [!WARNING]
> Linwin permanently erases data on the selected USB drive.
> Incorrect device selection may result in serious data loss.

Linwin is currently under development.

ISO contents are structurally validated before disk preparation,
but safety checks do not guarantee complete protection against
accidental data loss. Btrfs root filesystems are conservatively
rejected because all backing devices cannot be verified from one source path.

Do not use Linwin on devices containing important
data. Destructive operations must be verified
in an isolated test environment before deployment.

## Build System

Linwin uses GitHub Actions for automated builds.

The build workflow performs:

- Bash syntax validation
- ShellCheck static analysis
- Perl unit tests
- Debian package creation
- TAR.GZ archive creation
- Package integrity verification
- SHA-256 checksum generation
- Build artifact uploads

### Build Outputs

| File | Description |
|------|-------------|
| linwin_1.6.0_amd64.deb | Debian installation package |
| linwin-1.6.0.tar.gz | Portable Linux distribution |
| SHA256SUMS | Package integrity checksums |

The build workflow does not format physical disks
or execute destructive USB operations.

## Testing

```bash
make check   # bash -n and ShellCheck on linwin.sh
make test    # check plus the static test suite, --version and --diagnostics
```

## Releases

New release builds are triggered by Git tags
such as `v1.6.0`.

Release packages are automatically generated
and uploaded to GitHub Releases as drafts.

## Verify Package Integrity

```bash
sha256sum -c SHA256SUMS
```

## Documentation

- [Installation](docs/INSTALLATION.md)
- [Usage](docs/USAGE.md)
- [Safety](docs/SAFETY.md)
- [Building](docs/BUILDING.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)
- [Contributing](docs/CONTRIBUTING.md)
- [Changelog](docs/CHANGELOG.md)
- [Roadmap](docs/ROADMAP.md)

## Uninstallation

For Debian-based distributions:

```bash
sudo apt remove linwin
```
