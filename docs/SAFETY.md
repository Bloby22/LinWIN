# Safety

**Experimental software: risk of irreversible data loss.**

LinWIN performs privileged, destructive disk operations. Use only an isolated VM with disposable virtual storage. A successful CI build is not evidence that disk selection or formatting is safe.

## Current safeguards in the code

- Requires a writable block device whose type is `disk` and whose transport is reported as USB.
- Attempts to identify the root filesystem's backing disk through `findmnt` and `lsblk`; uncertain or non-block root sources are rejected.
- Conservatively rejects all target selection when the root filesystem is Btrfs. A single Btrfs device path cannot prove that all devices in a multi-device filesystem are protected.
- Checks target and partition mount points, active block-device holders, and several filesystem signatures, including swap, LVM, Linux RAID, LUKS, ZFS and bcache.
- Displays device information and requires an exact typed confirmation before destructive work.
- Rechecks eligibility and a disk fingerprint immediately before partition-table changes.
- Checks the ISO structure and basic target capacity before formatting. `--dry-run` stops before target USB formatting or copying.

These checks reduce risk; they do not prove that a device is safe.

## Known limitations

- Device transport and storage topology reporting vary across Linux systems and hardware. USB bridges may report incomplete or misleading identity information.
- The disk fingerprint (size, serial, WWN and model) is not a cryptographic or globally unique identity.
- Complex storage stacks and unusual mount/swap configurations need more integration testing. Do not assume every RAID, LVM, encryption or multi-device arrangement is recognized.
- ISO validation is structural; it does not prove that the image is authentic or bootable. Use `--sha256` with a hash obtained from a trusted publisher.
- The current media layout is GPT/FAT32 for UEFI only. Legacy BIOS support and broad hardware compatibility are not verified.
- Static tests and CI do not exercise destructive operations against real block devices.

## Testing policy

Use only an isolated virtual machine with disposable virtual disks for integration testing. Never test destructive paths against a host disk or valuable USB drive. Keep releases experimental until disk-safety regression tests and boot tests have been completed and reviewed.
