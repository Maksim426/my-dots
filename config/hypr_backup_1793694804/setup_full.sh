#!/bin/bash

echo "=== 1. Установка и запуск служб для отображения флешек в Thunar ==="
sudo pacman -S --needed --noconfirm gvfs udisks2
systemctl --user enable --now gvfs-daemon

echo "=== 2. Очистка старых биндов и переназначение Super + E ==="
HYPR_DIR="$HOME/.config/hypr"
CONF="$HYPR_DIR/hyprland.conf"

# Резервная копия папки конфигов
cp -r "$HYPR_DIR" "${HYPR_DIR}_backup_$(date +%s)"

# Удаляем любые упоминания вызова dolphin и биндов Super+E из всех файлов конфига Hyprland
find "$HYPR_DIR" -type f -exec sed -i '/exec,.*dolphin/d' {} +
find "$HYPR_DIR" -type f -exec sed -i '/bind = \$mainMod, E,/d' {} +
find "$HYPR_DIR" -type f -exec sed -i '/bind = SUPER, E,/d' {} +

# Заменяем переменные $fileManager на thunar, если они используются
find "$HYPR_DIR" -type f -exec sed -i 's/$fileManager\s*=\s*dolphin/$fileManager = thunar/g' {} +

# Добавляем чистые правила в конец основного hyprland.conf
cat << 'APP' >> "$CONF"

# === Настройки биндов ===
$mainMod = SUPER
bind = $mainMod, E, exec, thunar

# === Настройки прозрачности ===
decoration {
    active_opacity = 0.93
    inactive_opacity = 0.85
}

# Прозрачность для файлового менеджера и архиваторов
windowrulev2 = opacity 0.88 0.78, class:^(thunar)$
windowrulev2 = opacity 0.88 0.78, class:^(org.kde.ark)$
windowrulev2 = opacity 0.88 0.78, class:^(file-roller)$

# Исключение: Терминалы остаются 100% непрозрачными
windowrulev2 = opacity 1.0 override 1.0 override, class:^(kitty)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(foot)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(org.wezfurlong.wezterm)$
windowrulev2 = opacity 1.0 override 1.0 override, class:^(alacritty)$
APP

echo "=== 3. Перезагрузка конфигурации Hyprland ==="
hyprctl reload

echo "Готово! Нажми Super + E или проверь флешки в Thunar."
