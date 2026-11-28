#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
for lang in CZ EN PL DE SK; do
    grep -q "LANG_CODE=\"$lang\"" linwin.sh
done
printf '%s\n' 'Static language selection checks passed.'
