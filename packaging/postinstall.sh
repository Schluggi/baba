#!/bin/sh
# Refresh the smartmontools drive database after install/upgrade.
# Soft-fail so offline or transient network issues do not abort packaging.

cmd="$(command -v update-smart-drivedb 2>/dev/null || true)"
if [ -z "$cmd" ] && [ -x /usr/sbin/update-smart-drivedb ]; then
  cmd=/usr/sbin/update-smart-drivedb
fi

if [ -z "$cmd" ]; then
  echo "baba: update-smart-drivedb not found; skip drive database update" >&2
  exit 0
fi

echo "baba: updating smartmontools drive database..."
if ! "$cmd"; then
  echo "baba: update-smart-drivedb failed (network?); run later: sudo update-smart-drivedb" >&2
fi

exit 0
