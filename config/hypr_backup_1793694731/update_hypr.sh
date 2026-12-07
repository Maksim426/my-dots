#!/bin/bash
CONF="$HOME/.config/hypr/hyprland.conf"

# Резервная копия
cp "$CONF" "$CONF.bak"

# 1. Бинд Super + E на открытие Thunar
if grep -q "bind = \$mainMod, E," "$CONF"; then
    sed -i 's/bind = \$mainMod, E, exec, .*/bind = \$mainMod, E, exec, thunar/' "$CONF"
else
    echo "bind = \$mainMod, E, exec, thunar" >> "$CONF"
fi

# 2. Настройки прозрачности для всех окон
cat << 'APP' >> "$CONF"

# === Прозрачность окон ===
decoration {
    active_opacity = 0.93
    inactive_opacity = 0.85
}

# Отдельная прозрачность для архиваторов и файлового менеджера
windowrulev2 = opacity 0.88 0.78, class:^(thunar)$
windowrulev2 = opacity 0.88 0.78, class:^(org.kde.ark)$
windowrulev2 = opacity 0.88 0.78, class:^(file-roller)$

# Исключение: Терминалы остаются полностью непрозрачными (100%)
windowrulev2 = opacity 1.0 override 1.0 override, class:^(kitty)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(foot)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(org.wezfurlong.wezterm)$
APP

echo "Конфиг обновлен! Super + E настроен на Thunar, терминал защищен от прозрачности."
