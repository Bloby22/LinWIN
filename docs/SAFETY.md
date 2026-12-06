# Safety

**Experimental software: risk of irreversible data loss.**

LinWIN performs privileged, destructive disk operations. Use only an isolated VM with disposable virtual storage. A successful CI build is not evidence that disk selection or formatting is safe.

## Current safeguards

- Checks for a writable block device of disk type.
- Requires USB transport or the removable flag.
- Attempts to identify and exclude the root filesystem's disk.
- Attempts to reject mounted filesystems.
- Displays disk information and requires typed confirmation.
- Rechecks the selected target before disk preparation.

## Known gaps

Root-device discovery can fail open and does not reliably cover complex storage topologies. Mount checks may miss failures or additional mount points. Swap, RAID, LVM, encrypted volumes and active device holders are not comprehensively protected. Device identity is not locked across selection and formatting. ISO content and capacity are not fully validated before erasure. Cleanup failures can be ignored, and temporary directories can be leaked.

## Release policy

Keep releases experimental or draft until these issues are addressed and regression tests pass. Do not treat any device displayed by the interface as guaranteed safe.
