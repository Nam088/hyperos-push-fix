#!/usr/bin/env bash
# Apply the push notification fix to apps on a connected Xiaomi HyperOS/MIUI phone.
#
# Usage:
#   ./fix.sh                      # apply to every package in apps.txt
#   ./fix.sh com.zing.zalo ...    # apply to the given packages only
#   ./fix.sh --revert [pkg ...]   # undo (defaults to apps.txt)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$ROOT/lib.sh"

script="unfreeze-notify.sh"
if [ "${1:-}" = "--revert" ]; then
  script="revert-notify.sh"
  shift
fi

require_adb

if [ "$#" -gt 0 ]; then
  pkgs=("$@")
else
  pkgs=()
  while IFS= read -r line; do pkgs+=("$line"); done < <(default_packages)
fi
[ "${#pkgs[@]}" -gt 0 ] || die "no packages given and apps.txt is empty"

remote="/data/local/tmp/$script"
adb push "$ROOT/device/$script" "$remote" >/dev/null
adb shell sh "$remote" "${pkgs[@]}"
