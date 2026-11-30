#!/usr/bin/env bash
# Update a source checkout without executing downloaded code.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
export GIT_TERMINAL_PROMPT=0
[[ "$(git remote get-url origin)" == "https://github.com/Bloby22/LinWIN.git" ]] || { echo "Unexpected origin" >&2; exit 1; }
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
    git branch "linwin-backup-$(date -u +%Y%m%dT%H%M%SZ)" HEAD
    git -c core.hooksPath=/dev/null merge --ff-only FETCH_HEAD
    ;;
  *) echo "Usage: bash scripts/upgrade.sh [--check|--upgrade]" >&2; exit 2 ;;
esac
