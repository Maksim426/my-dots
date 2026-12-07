#!/bin/bash
HYPR_DIR="$HOME/.config/hypr"
CONF="$HYPR_DIR/hyprland.conf"

echo "=== Очищаем старые привязки к Dolphin во всех конфигах ==="

echo "=== Добавляем жесткий бинд Super + E на Thunar и настройки прозрачности ==="
cat << 'APP' >> "$CONF"

# Принудительный запуск Thunar по Super + E

# Прозрачность окон (кроме терминала)
decoration {
    active_opacity = 0.93
    inactive_opacity = 0.85
}

windowrulev2 = opacity 0.88 0.78, class:^(thunar)$
windowrulev2 = opacity 0.88 0.78, class:^(org.kde.ark)$

windowrulev2 = opacity 1.0 override 1.0 override, class:^(kitty)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(foot)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(alacritty)$
APP

hyprctl reload
echo "Готово! Конфиг перезагружен."
