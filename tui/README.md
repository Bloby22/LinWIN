# LinWIN 2.0 Rust frontend

Development preview. Disk inventory is read-only; existing Bash and PowerShell backends handle media creation.

## Build and test

```sh
cd tui
cargo build --release
cargo test
cargo run -- --help
cargo run -- --doctor
cargo run -- --devices
cargo run -- --iso-info image.iso
cargo run -- --verify image.iso EXPECTED_SHA256
```

Use an independently trusted expected digest. A matching digest does not establish bootability or safety.

Run without arguments for the TUI. Arrow keys navigate, Enter opens details, Page Up/Down scrolls, Q/Escape/Ctrl+C exits. Small terminals use a compact menu.

## Rust CLI source updates

Run from the `tui` directory with a trusted local checkout at `..`:

```sh
cargo run -- --check-update ..
cargo run -- --upgrade ..
cargo run -- --backups ..
cargo run -- --rollback .. BACKUP_BRANCH
```

These commands execute the local checkout updater using Bash. Only point them at a trusted checkout.

## Source checkout updates

From the repository root in Bash:

```sh
bash scripts/upgrade.sh --check
bash scripts/upgrade.sh --upgrade
bash scripts/upgrade.sh --backups
bash scripts/upgrade.sh --rollback BACKUP_BRANCH
```

Upgrade requires a clean main checkout and a fast-forward update. Rollback switches to a backup branch without rewriting main. Return with `git switch main`. Installed packages and standalone binaries are not updated by this mechanism.

CI tests the Rust frontend on Linux and Windows; `make test` checks the legacy backend and local updater safeguards.
