#!/usr/bin/env bash
# Show why push notifications are missing or late on a Xiaomi HyperOS/MIUI phone.
#
# Usage: ./diagnose.sh [package ...]   (defaults to apps.txt)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$ROOT/lib.sh"
require_adb

if [ "$#" -gt 0 ]; then
  pkgs=("$@")
else
  pkgs=()
  while IFS= read -r line; do pkgs+=("$line"); done < <(default_packages)
fi

section() { printf '\n=== %s ===\n' "$1"; }

section "Device"
adb shell 'echo "Android $(getprop ro.build.version.release), $(getprop ro.mi.os.version.name) $(getprop ro.build.version.incremental), region $(getprop ro.miui.region)"'

section "Google Play Services / FCM"
if adb shell pm path com.google.android.gms >/dev/null 2>&1; then
  adb shell dumpsys activity service com.google.android.gms/.gcm.GcmService \
    | grep -E 'connected=|Is client connected' || echo "could not read FCM state"
else
  echo "Google Play Services is NOT installed: apps that rely on FCM cannot receive push."
fi

section "Recent FCM deliveries (No response / Failed = app was blocked)"
pattern=$(IFS='|'; echo "${pkgs[*]}" | sed 's/\./\\./g')
adb shell dumpsys activity service com.google.android.gms/.gcm.GcmService \
  | grep -E 'broadcast' | grep -E "$pattern" | tail -n 20 || echo "(none)"

section "System blocks in logcat (Greezer / autostart)"
adb logcat -d -b all 2>/dev/null \
  | grep -E 'Greezer Denial.*c2dm|not permitted to +auto start' \
  | grep -E "$pattern" | tail -n 15 || echo "(none)"

section "Low memory kills (lmkd) of these apps"
# killinfo is logged by lmkd: field 2 is the process name. A kill right after a
# push started the app means the notification is lost to memory pressure.
adb logcat -d -b all 2>/dev/null \
  | grep -E ' killinfo: \[' | grep -E "$pattern" \
  | sed -E 's/^([0-9-]+ [0-9:.]+).*killinfo: \[[0-9]+,([^,]+),.*/\1  killed \2/' \
  | tail -n 15 || echo "(none)"

section "Per app state"
printf '%-36s %-8s %-10s %-10s %s\n' PACKAGE BUCKET AUTOSTART BACKGROUND DOZE_WHITELIST
whitelist=$(adb shell dumpsys deviceidle whitelist)
for p in "${pkgs[@]}"; do
  if ! adb shell pm path "$p" >/dev/null 2>&1; then
    printf '%-36s not installed\n' "$p"
    continue
  fi
  bucket=$(adb shell am get-standby-bucket "$p" | tr -d '\r')
  auto=$(adb shell appops get "$p" 10008 | head -n1 | sed -E 's/.*: ([a-z]+).*/\1/' | tr -d '\r')
  bg=$(adb shell appops get "$p" RUN_ANY_IN_BACKGROUND | head -n1 | sed -E 's/.*: ([a-z]+).*/\1/' | tr -d '\r')
  if grep -q ",$p," <<<"$whitelist"; then wl=yes; else wl=no; fi
  printf '%-36s %-8s %-10s %-10s %s\n' "$p" "$bucket" "$auto" "$bg" "$wl"
done
