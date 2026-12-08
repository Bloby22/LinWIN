# Usage

LinWIN is an interactive Windows installation media creator. Version 1.5.3 is intended for isolated testing, not production disks.

## Interface

The interface offers Czech, English, Polish, German and Slovak. It searches common localized download directories for ISO files and accepts a custom path. It then displays eligible disks with available model, size and serial information and requests explicit confirmation.

## Media format

The current implementation creates GPT and FAT32 media for UEFI. It copies installation files and splits install.wim when larger than 4,294,967,295 bytes (the FAT32 maximum) into 3800 MiB parts. Oversized install.esd files are rejected.

Legacy BIOS support is not implemented. Boot compatibility has not been verified across hardware.

## Important

Disk preparation is destructive. ISO contents are validated before disk preparation. Do not use valuable disks. See [Safety](SAFETY.md).
