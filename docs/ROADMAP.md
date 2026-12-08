# Roadmap

This roadmap distinguishes implemented checks from work that still needs validation. It is not a release schedule.

## Safety and reliability

- [x] Require a writable USB-transport disk device.
- [x] Fail closed when root filesystem discovery is uncertain.
- [x] Conservatively reject target selection on Btrfs root filesystems.
- [x] Check reported mount points, active device holders and selected filesystem signatures.
- [x] Recheck target eligibility and disk fingerprint before formatting.
- [x] Validate required ISO structure and basic target capacity before formatting.
- [ ] Add runtime regression tests using disposable virtual block devices.
- [ ] Improve protection and test coverage for unusual RAID, LVM, encryption, swap and multi-device storage layouts.
- [ ] Test device identity behavior with USB bridges that omit serial or WWN data.
- [ ] Make cleanup failures visible and verify temporary-file cleanup under interruption.

## Quality and distribution

- [x] Add a non-destructive target dry-run path.
- [x] Add single-instance process locking.
- [x] Build DEB and portable TAR.GZ packages with SHA-256 checksums.
- [x] Derive build package version from the application source.
- [ ] Verify UEFI boot compatibility in QEMU and on supported hardware.
- [ ] Expand automated localization and error-path tests.
- [ ] Review documentation after each behavior change.

## Compatibility

- GPT/FAT32 with UEFI is the current supported design target.
- Legacy BIOS and NTFS/UEFI:NTFS support are not implemented.
- Hardware compatibility is not yet comprehensively verified.
