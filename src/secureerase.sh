#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || -z "${1:-}" ]]; then
  echo "Usage: $0 /dev/sdX" >&2
  exit 1
fi

DEVICE="$1"
HDPARM=/sbin/hdparm

IDENT="$(sudo "$HDPARM" -I "$DEVICE")"
echo "$IDENT" | grep -i 'SECURITY ERASE' || true

if echo "$IDENT" | grep 'supported: enhanced erase' | grep -qv 'not'; then
  MODE=--security-erase-enhanced
  LABEL="enhanced security erase"
elif echo "$IDENT" | grep -qi 'SECURITY ERASE UNIT'; then
  MODE=--security-erase
  LABEL="security erase"
else
  echo "Error: $DEVICE does not support ATA Security Erase (neither enhanced nor normal)." >&2
  exit 1
fi

echo "Using $LABEL ($MODE) on $DEVICE"
sudo "$HDPARM" --user-master u --security-set-pass GEHEIM "$DEVICE"
time sudo "$HDPARM" --user-master u "$MODE" GEHEIM "$DEVICE"
