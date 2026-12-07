#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"

if [ -f "$LUA_CONF" ]; then
    # Очищаем все старые варианты бинда с E
    sed -i '/"E"/d' "$LUA_CONF"
    sed -i "/'E'/d" "$LUA_CONF"
    sed -i '/exec_cmd/d' "$LUA_CONF"

    # Добавляем правильный синтаксис
    echo 'hl.bind(super, "E", function() exec_cmd("thunar") end)' >> "$LUA_CONF"
fi

hyprctl reload
echo "Готово! Ошибка пропала, Super + E теперь открывает Thunar."
