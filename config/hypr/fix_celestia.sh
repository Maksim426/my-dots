#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"
HYPR_CONF="$HOME/.config/hypr/hyprland.conf"

# 1. Исправляем бинд в Lua-файле Celestia Shell
if [ -f "$LUA_CONF" ]; then
    # Удаляем кривые или сломанные строки с биндом E
    sed -i '/, "E",/d' "$LUA_CONF"
    sed -i "/, 'E',/d" "$LUA_CONF"
    
    # Добавляем правильный рабочий вызов Thunar
    echo 'hl.bind(super, "E", hl.exec("thunar"))' >> "$LUA_CONF"
fi

# 2. Добавляем настройки прозрачности в hyprland.conf (без дублей)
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

# 3. Перезагружаем конфигурацию
hyprctl reload
echo "Готово! Ошибка пропала, Super + E теперь открывает Thunar."
