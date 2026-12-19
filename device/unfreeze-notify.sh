#!/system/bin/sh
# Runs ON the phone (via `adb shell sh`). Lets the given apps be woken up by
# push notifications on Xiaomi HyperOS / MIUI China ROMs.
#
# Usage: sh unfreeze-notify.sh <package> [<package> ...]
#
# What it changes per package (all reversible, see revert-notify.sh):
#   1. MIUI autostart permission (appop 10008)          -> allow
#   2. Android background restrictions (appops)          -> allow
#   3. Doze (deviceidle) user whitelist                  -> add
#   4. App standby bucket                                -> active (may be reset by the system later)

if [ "$#" -eq 0 ]; then
  echo "usage: sh unfreeze-notify.sh <package> [<package> ...]" >&2
  exit 2
fi

status=0
for p in "$@"; do
  if ! pm path "$p" >/dev/null 2>&1; then
    echo "skip  $p (not installed)"
    continue
  fi

  ok=1
  appops set "$p" 10008 allow                   || ok=0  # MIUI autostart
  appops set "$p" RUN_ANY_IN_BACKGROUND allow   || ok=0
  appops set "$p" RUN_IN_BACKGROUND allow       || ok=0
  dumpsys deviceidle whitelist +"$p" >/dev/null || ok=0  # persists across reboot
  am set-standby-bucket "$p" active             || ok=0

  if [ "$ok" -eq 1 ]; then
    echo "ok    $p"
  else
    echo "FAIL  $p (one or more steps failed, see errors above)"
    status=1
  fi
done
exit "$status"
