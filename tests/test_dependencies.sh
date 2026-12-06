#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
for cmd in parted mkfs.vfat wimlib-imagex rsync wipefs lsblk findmnt mount umount; do
    grep -qw "$cmd" linwin.sh
done
printf '%s\n' 'Static dependency references found.'
