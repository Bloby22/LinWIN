# Roadmap

The following items are proposals, not implemented guarantees or scheduled commitments.

## Safety priorities

- Fail closed when system disk discovery fails.
- Protect active mounts, swap, RAID, LVM, encryption and device holders.
- Bind target identity across selection and destructive operations.
- Validate ISO contents and required capacity before disk preparation.
- Add a non-destructive dry-run mode and process locking.
- Make partition discovery and cleanup reliable.

## Quality and distribution

- Add automated regression tests using disposable virtual storage.
- Verify UEFI boot compatibility in QEMU and on supported hardware.
- Improve localization and error reporting.
- Expand packaging and documentation after safety validation.
