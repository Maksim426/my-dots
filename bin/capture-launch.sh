#!/usr/bin/env bash
# SUPER+SHIFT+R — скриншот выделенной области (регион выбирается slurp, снимает grim).
# Готовый файл сохраняется в ~/Pictures/Screenshots; если установлен swappy,
# открывается в нём для быстрой аннотации.
set -euo pipefail

region="$(slurp || true)"
[[ -n "$region" ]] || exit 0

dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/screenshot-$(date +%Y%m%d-%H%M%S).png"
grim -g "$region" "$file"

if command -v swappy >/dev/null 2>&1; then
    swappy -f "$file" >/dev/null 2>&1 &
elif command -v notify-send >/dev/null 2>&1; then
    notify-send "Скриншот сохранён" "$file"
fi
