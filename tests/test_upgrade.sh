#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
git init -q -b main
git config user.name Test
git config user.email test@example.invalid
mkdir scripts
cp "$root/scripts/upgrade.sh" scripts/
git add scripts
git commit -qm initial
git remote add origin https://example.invalid/repo
if bash scripts/upgrade.sh --backups; then
  echo "Unexpected origin accepted" >&2; exit 1
fi
git remote set-url origin https://github.com/Bloby22/LinWIN.git
touch dirty
if bash scripts/upgrade.sh --backups; then
  echo "Dirty checkout accepted" >&2; exit 1
fi
rm dirty
git branch linwin-backup-20260101T000000Z
bash scripts/upgrade.sh --backups | grep -F linwin-backup-20260101T000000Z
if bash scripts/upgrade.sh --rollback main; then
  echo "Invalid rollback accepted" >&2; exit 1
fi
bash scripts/upgrade.sh --rollback linwin-backup-20260101T000000Z
test "$(git branch --show-current)" = linwin-backup-20260101T000000Z
echo "Updater local safety tests passed"
