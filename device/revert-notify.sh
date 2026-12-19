#!/system/bin/sh
# Runs ON the phone (via `adb shell sh`). Undoes unfreeze-notify.sh for the
# given packages, returning them to the ROM defaults.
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
  appops reset "$p"                              # restore all appops to default
  dumpsys deviceidle whitelist -"$p" >/dev/null
  echo "reset $p"
done
