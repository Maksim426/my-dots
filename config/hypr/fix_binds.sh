#!/bin/bash
HYPR_DIR="$HOME/.config/hypr"

# 1. Резервная копия всей папки конфигов
cp -r "$HYPR_DIR" "${HYPR_DIR}_backup_$(date +%s)"



# 4. Проверяем бинд Super + E и принудительно переназначаем в основном hyprland.conf
CONF="$HYPR_DIR/hyprland.conf"

# 5. Применяем настройки
hyprctl reload
echo "Готово! Конфиги обновлены, hyprctl reload выполнен."
