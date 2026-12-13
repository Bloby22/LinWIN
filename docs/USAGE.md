# Usage

LinWIN 1.6.0 is an interactive Windows installation media creator. It is experimental and intended for isolated testing, not production disks.

## Interface

The interface offers Czech, English, Polish, German and Slovak. It searches common localized download directories for ISO files and accepts a custom path, or downloads an ISO from an HTTPS URL. URL downloads require `curl`; redirects are restricted to HTTPS. It then displays eligible USB-transport disks with available model, size and serial information and requests explicit confirmation.

## Media format

The current implementation creates GPT and FAT32 media for UEFI. It copies installation files and splits `install.wim` when larger than 4,294,967,295 bytes (the FAT32 maximum) into 3800 MiB parts. Oversized `install.esd` files are rejected.

Legacy BIOS support is not implemented. Boot compatibility has not been verified across hardware.

## Dry run

`--dry-run` performs ISO and target checks, then stops before formatting or copying to the target USB. It can still create a temporary verified ISO copy, temporary mount directories and a log entry. It does not mean that the entire computer's filesystem remains untouched.

## Important

Disk preparation is destructive. The safety checks reduce risk but do not guarantee that every storage topology is recognized. Use only disposable virtual storage while testing. See [Safety](SAFETY.md).
