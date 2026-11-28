
# Linwin

![Version](https://img.shields.io/badge/version-1.0-blue)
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
- USB device detection
- Basic device safety checks
- Destructive operation confirmation
- GPT partition table support
- FAT32 filesystem support
- UEFI boot support
- Automatic splitting of large WIM files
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
- Root privileges
- Windows ISO image
- USB flash drive
- parted
- dosfstools
- wimlib
- rsync
- util-linux
- mount

## Installation

### Debian, Ubuntu and Linux Mint

Download the DEB package when available from
[GitHub Releases](https://github.com/Bloby22/LinWIN/releases).

```bash
sudo apt install ./linwin_1.0_all.deb
```

### Portable TAR.GZ package

```bash
tar -xzf linwin-1.0.tar.gz
cd linwin-1.0
```

### Install dependencies

Debian, Ubuntu and Linux Mint:

```bash
sudo apt update
sudo apt install bash parted dosfstools wimtools rsync util-linux mount
```

Arch Linux:

```bash
sudo pacman -S --needed bash parted dosfstools wimlib rsync util-linux
```

Fedora:

```bash
sudo dnf install bash parted dosfstools wimlib-utils rsync util-linux
```

### From source

```bash
git clone https://github.com/Bloby22/LinWIN.git
cd LinWIN
chmod +x linwin.sh
```

## Usage

Once safety testing is complete, the installed
utility can be launched with:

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

## Safety Warning

> [!WARNING]
> Linwin permanently erases data on the selected USB drive.
> Incorrect device selection may result in serious data loss.

Linwin is currently under development.

Existing safety checks do not guarantee complete
protection against accidental data loss.

Do not use Linwin on devices containing important
data. Destructive operations must be verified
in an isolated test environment before deployment.

## Build System

Linwin uses GitHub Actions for automated builds.

The build workflow performs:

- Bash syntax validation
- ShellCheck static analysis
- Debian package creation
- TAR.GZ archive creation
- Package integrity verification
- SHA-256 checksum generation
- Build artifact uploads

### Build Outputs

| File | Description |
|------|-------------|
| linwin_1.0_all.deb | Debian installation package |
| linwin-1.0.tar.gz | Portable Linux distribution |
| SHA256SUMS | Package integrity checksums |

The build workflow does not format physical disks
or execute destructive USB operations.

## Releases

New release builds are triggered by Git tags
such as `v1.0` or `v1.1`.

Release packages are automatically generated
and uploaded to GitHub Releases as drafts.

## Verify Package Integrity

```bash
sha256sum -c SHA256SUMS
```

## Uninstallation

For Debian-based distributions:

```bash
sudo apt remove linwin
```

## Project Structure

```text
LinWIN/
├── .github/
│   └── workflows/
│       ├── build.yml
│       └── release.yml
├── linwin.sh
├── README.md
└── LICENSE
```

## Roadmap

- [x] Interactive interface
- [x] Multilingual support
- [x] ISO detection
- [x] USB device detection
- [x] GPT and FAT32 support
- [x] WIM splitting
- [x] Build workflow configuration
- [x] Release workflow configuration
- [ ] Complete system disk protection
- [ ] USB identity verification
- [ ] LVM, RAID, LUKS and SWAP protection
- [ ] ISO validation before formatting
- [ ] USB capacity validation
- [ ] Dry-run mode
- [ ] Process locking
- [ ] Automated integration tests
- [ ] Verified Secure Boot compatibility
- [ ] Stable release

## Contributing

Contributions, translations, bug reports and feature
suggestions are welcome.

- Report bugs using GitHub Issues.
- Submit improvements using pull requests.
- Follow existing coding conventions.
- Write source code comments in English.

## Author

**Michal (Bloby22)**

- GitHub: https://github.com/Bloby22/
- Email: michal@bloby.fun

## License

Linwin is released under the MIT License.

See the [LICENSE](LICENSE) file for details.

Copyright (c) 2026 Michal

---

**Linwin — Windows installation media, created on Linux.**
