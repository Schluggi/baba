#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || -z "${1:-}" ]]; then
  echo "Usage: $0 /dev/sdX" >&2
  exit 1
fi

DEVICE="$1"
HDPARM=/sbin/hdparm
PASS=GEHEIM

format_duration() {
  local total="${1:-0}"
  local hours=$((total / 3600))
  local mins=$(((total % 3600) / 60))
  local secs=$((total % 60))
  if ((hours > 0)); then
    printf '%dh %02dm %02ds' "$hours" "$mins" "$secs"
  elif ((mins > 0)); then
    printf '%dm %02ds' "$mins" "$secs"
  else
    printf '%ds' "$secs"
  fi
}

# Parse ATA estimate like "2min" / "1hour" / "48min" into seconds.
parse_ata_estimate() {
  local raw="$1"
  local n unit
  if [[ "$raw" =~ ^([0-9]+)[[:space:]]*(min|mins|minute|minutes|hour|hours|hr|hrs|sec|secs|second|seconds)$ ]]; then
    n="${BASH_REMATCH[1]}"
    unit="${BASH_REMATCH[2],,}"
    case "$unit" in
      min|mins|minute|minutes) echo $((n * 60)) ;;
      hour|hours|hr|hrs) echo $((n * 3600)) ;;
      sec|secs|second|seconds) echo "$n" ;;
      *) echo 0 ;;
    esac
  else
    echo 0
  fi
}

IDENT="$(sudo "$HDPARM" -I "$DEVICE")"

if echo "$IDENT" | grep 'supported: enhanced erase' | grep -qv 'not'; then
  MODE=--security-erase-enhanced
  LABEL="Enhanced Security Erase"
  ESTIMATE_RAW="$(
    echo "$IDENT" \
      | grep -oE '[0-9]+[[:space:]]*[A-Za-z]+ for ENHANCED SECURITY ERASE UNIT' \
      | head -1 \
      | sed 's/ for ENHANCED SECURITY ERASE UNIT//'
  )"
elif echo "$IDENT" | grep -qi 'SECURITY ERASE UNIT'; then
  MODE=--security-erase
  LABEL="Security Erase"
  ESTIMATE_RAW="$(
    echo "$IDENT" \
      | grep -oE '[0-9]+[[:space:]]*[A-Za-z]+ for SECURITY ERASE UNIT' \
      | head -1 \
      | sed 's/ for SECURITY ERASE UNIT//'
  )"
else
  echo "Error: $DEVICE does not support ATA Security Erase (neither enhanced nor normal)." >&2
  exit 1
fi

ESTIMATE_SECS="$(parse_ata_estimate "${ESTIMATE_RAW:-}")"
if [[ -n "${ESTIMATE_RAW:-}" && "$ESTIMATE_SECS" -gt 0 ]]; then
  ESTIMATE_DISPLAY="$(format_duration "$ESTIMATE_SECS") (${ESTIMATE_RAW})"
elif [[ -n "${ESTIMATE_RAW:-}" ]]; then
  ESTIMATE_DISPLAY="$ESTIMATE_RAW"
else
  ESTIMATE_DISPLAY="unbekannt"
fi

echo
echo "Device:          $DEVICE"
echo "Methode:         $LABEL"
echo "Geschätzte Zeit: $ESTIMATE_DISPLAY"
echo
echo "Starte Secure Erase …"
echo

sudo "$HDPARM" --user-master u --security-set-pass "$PASS" "$DEVICE"

START_TS="$(date +%s)"
sudo "$HDPARM" --user-master u "$MODE" "$PASS" "$DEVICE"
END_TS="$(date +%s)"
ELAPSED=$((END_TS - START_TS))

echo
echo "Secure Erase abgeschlossen."
echo "Geschätzte Zeit: $ESTIMATE_DISPLAY"
echo "Benötigte Zeit:  $(format_duration "$ELAPSED")"
echo
