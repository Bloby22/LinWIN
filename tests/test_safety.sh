#!/usr/bin/env bash
# Static checks only; never execute the destructive application.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
grep -q '^is_safe_target()' linwin.sh
grep -q '^has_mounted_children()' linwin.sh
grep -q 'is_safe_target "$TARGET_DEV" || die' linwin.sh
grep -q 'CONFIRM_WORD' linwin.sh
printf '%s\n' 'Static safeguard presence checks passed; runtime safety is NOT verified.'
