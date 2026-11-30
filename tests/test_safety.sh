#!/usr/bin/env bash
# Static checks only; never execute the destructive application.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
require() {
    grep -Fq -- "$1" linwin.sh || {
        printf 'Missing expected safeguard: %s\n' "$1" >&2
        exit 1
    }
}
require 'is_safe_target()'
require 'findmnt -nro SOURCE /'
require 'lsblk -snrpo NAME,TYPE'
require '(( physical == 1 )) || return 1'
require 'MOUNTPOINTS'
require '/holders'
require 'swap|LVM2_member|linux_raid_member|crypto_LUKS'
require 'is_safe_target "$TARGET_DEV" || die'
require 'CONFIRM_WORD'
require 'mount -t udf,iso9660 -o loop,ro,nosuid,nodev,noexec'
printf '%s\n' 'Static safeguard presence checks passed; runtime safety is NOT verified.'
