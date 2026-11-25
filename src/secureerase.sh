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

# Run hdparm, hide password chatter, keep real errors.
run_hdparm() {
  local output status
  set +e
  output="$(sudo "$HDPARM" "$@" 2>&1)"
  status=$?
  set -e

  if echo "$output" | grep -qiE 'SG_IO:|bad/missing sense data|Input/output error|failed:|PERMISSION DENIED'; then
    status=1
  fi

  if [[ "$status" -ne 0 ]]; then
    echo "$output" \
      | grep -vE '^security_password:' \
      | grep -vE 'password="' \
      | grep -viE 'SG_IO:|bad/missing sense data' \
      | grep -vE '^(/dev/[^:]+[[:space:]]*:|[[:space:]]*)$' \
      >&2 || true
    return 1
  fi
  return 0
}

try_disable_password() {
  echo "Attempting to clear the temporary security password…" >&2
  if run_hdparm --user-master u --security-disable "$PASS" "$DEVICE"; then
    echo "Temporary security password cleared." >&2
  else
    echo "Warning: could not clear the temporary password on $DEVICE." >&2
    echo "The drive may still be locked with password \"$PASS\"." >&2
  fi
}

IDENT="$(sudo "$HDPARM" -I "$DEVICE" 2>/dev/null)"

if echo "$IDENT" | grep -E $'\tfrozen' | grep -qv 'not'; then
  echo "Error: $DEVICE security is frozen. Secure erase cannot run." >&2
  echo "Unfreeze by hot-plugging the drive or suspending/resuming the system, then retry." >&2
  exit 1
fi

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
  ESTIMATE_DISPLAY="unknown"
fi

echo
echo "Device:         $DEVICE"
echo "Method:         $LABEL"
echo "Estimated time: $ESTIMATE_DISPLAY"
echo
echo "Starting secure erase…"

if ! run_hdparm --user-master u --security-set-pass "$PASS" "$DEVICE"; then
  echo "Error: failed to set the temporary security password on $DEVICE." >&2
  exit 1
fi

START_TS="$(date +%s)"
if ! run_hdparm --user-master u "$MODE" "$PASS" "$DEVICE"; then
  END_TS="$(date +%s)"
  ELAPSED=$((END_TS - START_TS))
  echo
  echo "Secure erase failed after $(format_duration "$ELAPSED")." >&2
  try_disable_password
  exit 1
fi
END_TS="$(date +%s)"
ELAPSED=$((END_TS - START_TS))

echo
echo "Secure erase completed."
echo "Estimated time: $ESTIMATE_DISPLAY"
echo "Elapsed time:   $(format_duration "$ELAPSED")"
echo
