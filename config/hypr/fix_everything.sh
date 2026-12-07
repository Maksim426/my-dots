#!/bin/bash
LUA_CONF="$HOME/.config/hypr/keybinds.lua"
HYPR_CONF="$HOME/.config/hypr/hyprland.conf"

# 1. Возвращаем рабочую строчку бинда на Thunar в Lua-конфиг
if [ -f "$LUA_CONF" ]; then
    # Восстанавливаем поврежденный запуск
    sed -i 's/exec_cmd(.*)/exec_cmd("thunar")/g' "$LUA_CONF"
    sed -i 's/exec(.*dolphin.*)/exec("thunar")/g' "$LUA_CONF"
    # Если строчка с Super+E удалилась полностью — дописываем в конец Lua
    if ! grep -q '"E"' "$LUA_CONF"; then
        echo 'hl.bind(super, "E", exec("thunar"))' >> "$LUA_CONF"
    fi
fi

# 2. Чистим дубликаты и прописываем правильную прозрачность в hyprland.conf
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

# 3. Перезагружаем конфигуратор
hyprctl reload
echo "Готово! Красная плашка с ошибкой должна исчезнуть, а Super + E теперь открывает Thunar."
