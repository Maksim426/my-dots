#!/usr/bin/env bash
set -euo pipefail

ICON_PATH="$(find /usr/share/icons/Papirus-Dark /usr/share/icons/hicolor -type f \( -name "printer.svg" -o -name "printer-symbolic.svg" -o -name "*canon*" -o -name "*print*" \) 2>/dev/null | grep -E "scalable|64x64|48x48|128x128" | head -n 1 || true)"

if [[ -z "$ICON_PATH" ]]; then
  ICON_PATH="$(find /usr/share/icons -type f \( -name "printer.svg" -o -name "printer-symbolic.svg" \) 2>/dev/null | head -n 1 || true)"
fi

if [[ -z "$ICON_PATH" ]]; then
  echo "Иконка принтера не найдена" >&2
  exit 1
fi

echo "Выбрана иконка: $ICON_PATH"

for app in cups.desktop canon-pixma-gseries-tool.desktop; do
  src="/usr/share/applications/$app"
  dst="$HOME/.local/share/applications/$app"
  if [[ -f "$src" ]]; then
    cp -f "$src" "$dst"
    if grep -q "^Icon=" "$dst"; then
      sed -i "s|^Icon=.*|Icon=$ICON_PATH|" "$dst"
    else
      printf "\nIcon=%s\n" "$ICON_PATH" >> "$dst"
    fi
    echo "Обновлён: $dst"
  fi
done

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/Papirus-Dark 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
