#!/bin/bash
HYPR_DIR="$HOME/.config/hypr"

# 1. Резервная копия всей папки конфигов
cp -r "$HYPR_DIR" "${HYPR_DIR}_backup_$(date +%s)"

# 2. Ищем и меняем переменные $fileManager с dolphin на thunar
find "$HYPR_DIR" -type f -exec sed -i 's/$fileManager\s*=\s*dolphin/$fileManager = thunar/g' {} +
find "$HYPR_DIR" -type f -exec sed -i 's/SET_FILEMANAGER\s*=\s*dolphin/SET_FILEMANAGER = thunar/g' {} +

# 3. Меняем вызовы dolphin на thunar во всех биндах
find "$HYPR_DIR" -type f -exec sed -i 's/\bexec,\s*dolphin\b/exec, thunar/g' {} +

# 4. Проверяем бинд Super + E и принудительно переназначаем в основном hyprland.conf
CONF="$HYPR_DIR/hyprland.conf"
sed -i '/bind = $mainMod, E,/d' "$CONF"
sed -i '/bind = SUPER, E,/d' "$CONF"
echo "bind = $mainMod, E, exec, thunar" >> "$CONF"

# 5. Применяем настройки
hyprctl reload
echo "Готово! Конфиги обновлены, hyprctl reload выполнен."
