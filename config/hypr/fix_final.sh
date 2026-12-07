#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"

if [ -f "$LUA_CONF" ]; then
    # Полностью стираем старые строки с клавишей E и вызовами exec
    sed -i '/"E"/d' "$LUA_CONF"
    sed -i "/'E'/d" "$LUA_CONF"
    sed -i '/exec_cmd/d' "$LUA_CONF"
    sed -i '/thunar/d' "$LUA_CONF"

    # Записываем корректный бинд через функцию
    echo 'hl.bind(super, "E", function() exec_cmd("thunar") end)' >> "$LUA_CONF"
fi

hyprctl reload
echo "Готово! Ошибка должна пропасть, проверяй Super + E."
