#!/usr/bin/env bash
set -euo pipefail

if pgrep -x scrcpy >/dev/null 2>&1; then
  exit 0
fi

adb start-server >/dev/null 2>&1

get_adb_target() {
  local existing
  existing=$(adb devices | awk 'NR>1 && $2=="device" && $1 ~ /:/ {print $1; exit}')
  if [[ -n "$existing" ]]; then
    printf '%s\n' "$existing"
    return 0
  fi

  adb mdns services | awk '/_adb-tls-connect\._tcp/ {print $NF; exit}'
}

TARGET=$(get_adb_target || true)

if [[ -z "${TARGET:-}" ]]; then
  notify-send "scrcpy" "Телефон по mDNS не найден. Проверь Wi-Fi и беспроводную отладку." 2>/dev/null || true
  exit 1
fi

adb connect "$TARGET" >/dev/null 2>&1 || true

exec scrcpy \
  -s "$TARGET" \
  --max-size 1920 \
  --video-bit-rate 8M \
  --max-fps 60 \
  --stay-awake
