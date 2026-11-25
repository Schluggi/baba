#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || -z "${1:-}" ]]; then
  echo "Usage: $0 /dev/sdX" >&2
  exit 1
fi

DEVICE="$1"
HDPARM=/sbin/hdparm
PASS=GEHEIM

# Same background badges as baba.py colorize().
colorize() {
  local color="$1"
  local text="$2"
  case "$color" in
    red)    printf '\x1b[0m\x1b[41m\x1b[1m%s\x1b[0m' "$text" ;;
    green)  printf '\x1b[0m\x1b[42m\x1b[1m%s\x1b[0m' "$text" ;;
    purple) printf '\x1b[0m\x1b[45m\x1b[1m%s\x1b[0m' "$text" ;;
    blue)   printf '\x1b[0m\x1b[44m\x1b[1m%s\x1b[0m' "$text" ;;
    dark)   printf '\x1b[0m\x1b[40m\x1b[1m%s\x1b[0m' "$text" ;;
    yellow) printf '\x1b[0m\x1b[1m\x1b[43m\x1b[30m%s\x1b[0m' "$text" ;;
    *)      printf '%s' "$text" ;;
  esac
}

status_badge() {
  case "$1" in
    ok)      colorize green  '    OK    ' ;;
    failed)  colorize red    '  FAILED  ' ;;
    warning) colorize yellow ' WARNING  ' ;;
    running) colorize blue   ' RUNNING  ' ;;
    *)       printf '%s' "$1" ;;
  esac
}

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

PASSWORD_SET=0
ERASE_DONE=0

is_usb_device() {
  local name sys
  name="${DEVICE##*/}"
  sys="$(readlink -f "/sys/block/${name}" 2>/dev/null || true)"
  [[ "$sys" == */usb* ]]
}

# True when ATA security is enabled (password active), not merely "supported".
security_is_enabled() {
  local ident
  ident="$(sudo "$HDPARM" -I "$DEVICE" 2>/dev/null || true)"
  echo "$ident" | grep -E $'\tenabled' | grep -qv 'not'
}

print_failure_hint() {
  echo >&2
  if is_usb_device; then
    echo "Hint: $DEVICE is connected via USB. Most USB bridges do not pass through" >&2
    echo "ATA Security Erase commands (hdparm -I may still look fine). Connect the" >&2
    echo "drive directly via SATA/NVMe or use a dock with ATA passthrough and retry." >&2
  else
    echo "Hint: ATA Security Erase often fails when the controller blocks the command," >&2
    echo "the drive is security-frozen, or the link is not a native SATA/NVMe path." >&2
    echo "Try a direct SATA/NVMe connection, or unfreeze via hot-plug / suspend-resume." >&2
  fi
}

# Remove the temporary password set by this script (no secure erase).
clear_temporary_password() {
  if [[ "$PASSWORD_SET" -ne 1 ]]; then
    return 0
  fi
  if ! security_is_enabled; then
    PASSWORD_SET=0
    echo "Status:         $(status_badge ok) no temporary password active" >&2
    return 0
  fi

  echo "Clearing temporary security password (without secure erase)…" >&2
  if run_hdparm --user-master u --security-disable "$PASS" "$DEVICE" \
     && ! security_is_enabled; then
    PASSWORD_SET=0
    echo "Status:         $(status_badge ok) temporary password cleared" >&2
    return 0
  fi

  echo "Status:         $(status_badge warning) could not clear temporary password on $DEVICE" >&2
  echo "The drive may still be locked with password \"$PASS\"." >&2
  echo "Remove it later with:" >&2
  echo "  sudo hdparm --user-master u --security-disable $PASS $DEVICE" >&2
  return 1
}

cleanup_on_exit() {
  if [[ "$ERASE_DONE" -eq 1 ]]; then
    return 0
  fi
  if [[ "$PASSWORD_SET" -eq 1 ]]; then
    clear_temporary_password || true
  fi
}

trap cleanup_on_exit EXIT

IDENT="$(sudo "$HDPARM" -I "$DEVICE" 2>/dev/null)"

if echo "$IDENT" | grep -E $'\tfrozen' | grep -qv 'not'; then
  echo "Status:         $(status_badge failed)" >&2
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
  echo "Status:         $(status_badge failed)" >&2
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
echo "Status:         $(status_badge running)"
echo
echo "Starting secure erase…"

if ! run_hdparm --user-master u --security-set-pass "$PASS" "$DEVICE"; then
  echo
  echo "Status:         $(status_badge failed)" >&2
  echo "Error: failed to set the temporary security password on $DEVICE." >&2
  print_failure_hint
  exit 1
fi

# Only treat the password as set if IDENTIFY confirms security is enabled.
if security_is_enabled; then
  PASSWORD_SET=1
else
  echo
  echo "Status:         $(status_badge failed)" >&2
  echo "Error: security password was not enabled on $DEVICE (command may have been ignored)." >&2
  print_failure_hint
  exit 1
fi

START_TS="$(date +%s)"
if ! run_hdparm --user-master u "$MODE" "$PASS" "$DEVICE"; then
  END_TS="$(date +%s)"
  ELAPSED=$((END_TS - START_TS))
  echo
  echo "Status:         $(status_badge failed)"
  echo "Secure erase failed after $(format_duration "$ELAPSED")." >&2
  clear_temporary_password || true
  print_failure_hint
  exit 1
fi
ERASE_DONE=1
PASSWORD_SET=0
END_TS="$(date +%s)"
ELAPSED=$((END_TS - START_TS))

echo
echo "Status:         $(status_badge ok)"
echo "Secure erase completed."
echo "Estimated time: $ESTIMATE_DISPLAY"
echo "Elapsed time:   $(format_duration "$ELAPSED")"
echo
