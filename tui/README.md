# LinWIN 2.0 terminal frontend

This is an experimental **read-only** Rust frontend for LinWIN, built with Ratatui and Crossterm. The stable Bash and PowerShell installation-media backends have not been replaced.

## Build and test

```sh
cd tui
cargo test
cargo run
```

The interactive menu uses keyboard arrows, Enter, and Q/Esc. It displays text-based ASCII pixel designs, not Nerd Font/Windows glyphs or emoji. It does not write to block devices.

## CLI operations

```sh
cargo run -- --version
cargo run -- --doctor
cargo run -- --devices
cargo run -- --iso-info /path/to/windows.iso
```

- `--doctor`: reports command availability and operating system.
- `--devices`: lists devices using read-only system inspection.
- `--iso-info`: reports ISO size and SHA-256, with no mounting or writing.
- `create` and `upgrade` in the UI are **information-only** placeholders. They do not execute installer or update commands. This is intentional until cross-platform integration and tests are completed.

## Safety

The frontend runs without elevated permissions and performs no partitioning, formatting or file copy operations. A digest alone does **not** prove a downloaded ISO is trustworthy; users need an independently authenticated expected digest. Do not treat this frontend as a completed v2.0.0 release.

## Development status

This branch is a preview and requires a Rust build/test run on supported Linux and Windows environments. Before enabling USB creation from the TUI, add explicit device identity verification, preview, confirmation, and post-operation verification integrated with the existing backend's safeguards. Before enabling updates, add authenticated release metadata, checksum/signature validation and rollback.
