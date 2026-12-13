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

- Reject target selection when the root filesystem is Btrfs because all backing devices cannot be verified from one source path.
- Align the minimum target size with decimal 8 GB.
- Clarify that dry-run does not format or copy to the target USB, but may create temporary files and logs.
- Derive CI package versions from the application source.
- Update safety, installation, usage and roadmap documentation to match the current implementation.
- See [Roadmap](ROADMAP.md) for remaining validation work.

## 1.6.0

- Add interactive ISO download from HTTPS URLs using curl; redirects are restricted to HTTPS.
- Store downloads in a private temporary directory and clean them up on exit.
- Reuse the private downloaded ISO for SHA-256 verification without making a second full-size copy.
- Add localized URL-download prompts in all five supported languages.

## 1.5.3

- `--help`, `--version` and `--diagnostics` now work in any argument position; `--help` prints full usage.
- `clear` no longer aborts the run when TERM is unset or clear is missing.
- Use the real FAT32 maximum file size (4,294,967,295 bytes) instead of 4,000,000,000.
- Store the verified ISO copy in /var/tmp when possible instead of /tmp (often tmpfs), with a free-space check before copying.
