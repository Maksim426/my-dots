#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"

if [ -f "$LUA_CONF" ]; then
    # Очищаем все кривые бинды с E
    sed -i '/"E"/d' "$LUA_CONF"
    sed -i "/'E'/d" "$LUA_CONF"
    sed -i '/exec_cmd/d' "$LUA_CONF"
    sed -i '/thunar/d' "$LUA_CONF"

    # Записываем правильный синтаксис без function()
    echo 'hl.bind(super, "E", exec_cmd("thunar"))' >> "$LUA_CONF"
fi

hyprctl reload
echo "Готово!"
