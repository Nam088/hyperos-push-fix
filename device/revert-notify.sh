#!/system/bin/sh
# Runs ON the phone (via `adb shell sh`). Undoes unfreeze-notify.sh for the
# given packages. Only the ops that unfreeze-notify.sh changed are touched, so
# other per-app choices (location, clipboard, MIUI permissions) are kept.
#
# Usage: sh revert-notify.sh <package> [<package> ...]

if [ "$#" -eq 0 ]; then
  echo "usage: sh revert-notify.sh <package> [<package> ...]" >&2
  exit 2
fi

for p in "$@"; do
  if ! pm path "$p" >/dev/null 2>&1; then
    echo "skip  $p (not installed)"
    continue
  fi
  appops set "$p" 10008 ignore                    # MIUI default: autostart off
  appops set "$p" RUN_ANY_IN_BACKGROUND default
  appops set "$p" RUN_IN_BACKGROUND default
  dumpsys deviceidle whitelist -"$p" >/dev/null
  am set-standby-bucket "$p" rare 2>/dev/null || true  # let the system re-rank it
  echo "reset $p"
done
