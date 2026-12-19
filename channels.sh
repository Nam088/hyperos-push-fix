#!/usr/bin/env bash
# List an app's notification channels, or open its notification settings page
# so you can switch off promotional channels by hand.
#
# Usage:
#   ./channels.sh <package>          # list channels and whether they are on
#   ./channels.sh --open <package>   # open the app's notification settings on the phone
#
# Android does not let adb change another app's channel importance, so turning
# a channel off has to be done on the phone (one tap after --open).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$ROOT/lib.sh"

open=0
if [ "${1:-}" = "--open" ]; then open=1; shift; fi
[ "$#" -eq 1 ] || die "usage: ./channels.sh [--open] <package>"
pkg="$1"

require_adb
adb shell pm path "$pkg" >/dev/null 2>&1 || die "$pkg is not installed"

if [ "$open" -eq 1 ]; then
  # 0x10008000 = NEW_TASK | CLEAR_TASK, so the page is not hidden behind an older settings task.
  adb shell am start -W -f 0x10008000 \
    -a android.settings.APP_NOTIFICATION_SETTINGS \
    --es android.provider.extra.APP_PACKAGE "$pkg" >/dev/null
  echo "Opened notification settings for $pkg on the phone."
  exit 0
fi

adb shell dumpsys notification --noredact \
  | awk -v P="$pkg" '
      index($0, "AppSettings: " P " ") { f = 1; next }
      f && /AppSettings: / { f = 0 }
      f' \
  | grep -oE "NotificationChannel\{mId='[^']*', mName=[^,]*.{0,80}mImportance=[0-9]+" \
  | sed -E "s/NotificationChannel\{mId='([^']*)', mName=([^,]*).*mImportance=([0-9]+)/\3|\2|\1/" \
  | awk -F'|' 'BEGIN { print "ON   CHANNEL_ID  ->  NAME" }
               { printf "%-4s %s  ->  %s\n", ($1 == 0 ? "off" : "on"), $3, $2 }'
