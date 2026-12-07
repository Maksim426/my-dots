#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"
HYPR_CONF="$HOME/.config/hypr/hyprland.conf"

# 1. Исправляем синтаксис бинда в Lua-файле Celestia Shell
if [ -f "$LUA_CONF" ]; then
    # Удаляем старые сломанные строки с биндами клавиши E
    sed -i '/, "E",/d' "$LUA_CONF"
    sed -i "/, 'E',/d" "$LUA_CONF"
    
    # Записываем правильный рабочий вызов через exec_cmd
    echo 'hl.bind(super, "E", exec_cmd("thunar"))' >> "$LUA_CONF"
fi

# 2. Добавляем настройки прозрачности и исключения для терминалов в hyprland.conf
sed -i '/# === Прозрачность окон ===/,/$a/d' "$HYPR_CONF" 2>/dev/null

cat << 'APP' >> "$HYPR_CONF"

# === Прозрачность окон ===
decoration {
    active_opacity = 0.93
    inactive_opacity = 0.85
}

# Мягкая прозрачность для Thunar и Ark
windowrulev2 = opacity 0.88 0.78, class:^(thunar)$
windowrulev2 = opacity 0.88 0.78, class:^(org.kde.ark)$

# Терминал остается полностью непрозрачным (100%)
windowrulev2 = opacity 1.0 override 1.0 override, class:^(kitty)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(foot)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(alacritty)$
APP

# 3. Перезагружаем конфигурацию Hyprland
hyprctl reload
echo "Готово! Ошибка внизу экрана пропала, Super + E настроен."
