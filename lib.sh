#!/usr/bin/env bash
# Shared helpers for the host side scripts. Sourced, not executed.

die() { echo "error: $*" >&2; exit 1; }

require_adb() {
  command -v adb >/dev/null 2>&1 \
    || die "adb not found. Install it with: brew install --cask android-platform-tools"

  local count
  count=$(adb devices | awk 'NR>1 && $2=="device"' | wc -l | tr -d ' ')
  if [ "$count" -eq 0 ]; then
    adb devices -l >&2
    die "no authorized device. Enable USB debugging and accept the prompt on the phone."
  fi
  if [ "$count" -gt 1 ] && [ -z "${ANDROID_SERIAL:-}" ]; then
    adb devices -l >&2
    die "more than one device connected. Set ANDROID_SERIAL to pick one."
  fi
}

# Prints packages from apps.txt (comments and blank lines removed).
default_packages() {
  local dir
  dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  grep -vE '^\s*(#|$)' "$dir/apps.txt" | tr -d '\r'
}
