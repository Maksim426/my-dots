#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"

if [ -f "$LUA_CONF" ]; then
    # Полностью удаляем все строки, где упоминается клавиша "E" или exec
    sed -i '/"E"/d' "$LUA_CONF"
    sed -i "/'E'/d" "$LUA_CONF"
    sed -i '/exec/d' "$LUA_CONF"

    # Записываем чистый и правильный бинд в конец файла
    echo 'hl.bind(super, "E", exec_cmd("thunar"))' >> "$LUA_CONF"
fi

hyprctl reload
echo "Исправлено! Проверь плашку ошибки и нажми Super + E."
