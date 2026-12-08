# Changelog

## 1.0 — 2026-11-28

Initial experimental version.

- Interactive Bash interface with five languages.
- ISO discovery and custom ISO path selection.
- USB disk discovery and basic target checks.
- GPT/FAT32 media preparation for UEFI.
- Large WIM splitting and installation file copying.
- GitHub Actions packaging for DEB and TAR.GZ with SHA-256 checksums.
- ShellCheck configuration and repository ignore rules.

The release packages were generated, but comprehensive runtime safety and hardware compatibility testing remain outstanding.

## Unreleased

- Added project documentation.
- See [Roadmap](ROADMAP.md) for proposed improvements.

## 1.5.3

- `--help`, `--version` and `--diagnostics` now work in any argument position; `--help` prints full usage.
- `clear` no longer aborts the run when TERM is unset or clear is missing.
- Use the real FAT32 maximum file size (4,294,967,295 bytes) instead of 4,000,000,000.
- Store the verified ISO copy in /var/tmp when possible instead of /tmp (often tmpfs), with a free-space check before copying.
