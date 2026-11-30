#!/usr/bin/env bash
# Update a source checkout without executing downloaded code.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
export GIT_TERMINAL_PROMPT=0
case "$(git remote get-url origin)" in
  https://github.com/Bloby22/LinWIN.git|https://github.com/Bloby22/LinWIN) ;;
  *) echo "Unexpected origin" >&2; exit 1 ;;
esac
[[ -z "$(git status --porcelain)" ]] || { echo "Working tree must be clean" >&2; exit 1; }
case "${1:---check}" in
  --check)
    git -c core.hooksPath=/dev/null fetch --no-tags origin main
    git log --oneline HEAD..FETCH_HEAD
    ;;
  --upgrade)
    [[ "$(git branch --show-current)" == main ]] || { echo "Upgrade requires main checkout" >&2; exit 1; }
    git -c core.hooksPath=/dev/null fetch --no-tags origin main
    git merge-base --is-ancestor HEAD FETCH_HEAD || { echo "Non-fast-forward update refused" >&2; exit 1; }
    if [[ "$(git rev-parse HEAD)" == "$(git rev-parse FETCH_HEAD)" ]]; then
      echo "Already up to date"; exit 0
    fi
    git branch "linwin-backup-$(date -u +%Y%m%dT%H%M%SZ)" HEAD
    git -c core.hooksPath=/dev/null merge --ff-only FETCH_HEAD
    ;;
  --backups)
    git branch --list "linwin-backup-*"
    ;;
  --rollback)
    backup="${2:-}"
    [[ "$backup" =~ ^linwin-backup-[0-9]{8}T[0-9]{6}Z$ ]] || { echo "Specify a backup branch from --backups" >&2; exit 2; }
    git show-ref --verify --quiet "refs/heads/$backup" || { echo "Backup not found" >&2; exit 1; }
    git -c core.hooksPath=/dev/null switch -- "$backup"
    echo "Switched to backup; main history is unchanged."
    ;;
  *) echo "Usage: bash scripts/upgrade.sh [--check|--upgrade|--backups|--rollback BRANCH]" >&2; exit 2 ;;
esac
