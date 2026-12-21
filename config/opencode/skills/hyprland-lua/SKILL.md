---
name: Hyprland Lua Config
description: Работа с конфигом Hyprland на этой машине (Lua-конфигурация Caelestia). Загружать при любых правках hyprland, keybinds, правил окон, мониторов, input, decoration.
---

# Hyprland Lua Config (эта машина)

## Что реально загружается
Hyprland стартует с `~/.config/hypr/hyprland.lua` (проверено по `hyprland.log`).
Цепочка:

- `~/.config/hypr/hyprland.lua` — точка входа
  - `require("hypr-vars")` → `~/.config/caelestia/hypr-vars.lua`
  - `require("variables")` → `~/.config/hypr/variables.lua`
  - `require("hyprland.env|general|input|misc|animations|decoration|group|execs|rules|gestures|keybinds")` → `~/.config/hypr/hyprland/*.lua`
  - `require("hypr-user")` → `~/.config/caelestia/hypr-user.lua`

`package.path` дополнен `~/.config/caelestia/?.lua`, поэтому `require("hypr-user")` может резолвиться в caelestia-каталог.

## Правила работы
1. Перед правкой проверяйте, какой файл реально активен: `grep -rn "<ключ>" ~/.config/hypr ~/.config/caelestia --include=*.lua`.
2. `*.conf` в `~/.config/hypr` НЕ загружаются (архив в `archive-*`: старые `hyprland.conf`, `keybinds.conf`, `hypr-user.conf`).
3. Дубли одного параметра в разных файлах: последний загруженный побеждает (например `kb_options` был и в `hyprland.conf`, и в `caelestia/hypr-user.lua` — правьте Lua-файл).
4. После правки: `hyprctl reload` и проверка через `hyprctl getoption <section>:<key>`.
5. Устройства клавиатур: `hyprctl devices` (per-device настройки могут переопределять input).
6. Правила слоёв: `hl.layer_rule({ match = { namespace = "^caelestia-drawers$" }, blur = true, ignore_alpha = 0.1 })`.
7. Ключевые бинды: `create_bind("<MOD + key>", hl.dsp.exec_cmd("cmd"))` в `hyprland/keybinds.lua`; остальные MOD-константы в `variables.lua` (kb*).
8. Мониторы: DP-2 (основной, 0x0) и eDP-1 (1920x0).

## Полезные команды
```sh
hyprctl reload
hyprctl getoption input:kb_options
hyprctl devices
hyprctl binds
hyprctl layers
hyprctl clients
```

## Осторожно
- Не ломать `grp:alt_shift_toggle` (пользователь хочет Alt+Shift).
- Legacy `.conf` не удалять, а архивировать.
- `hyprctl keyword` для правил (`layerrule`) в этой версии не работает — правила только в Lua-конфиге.
