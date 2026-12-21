---
name: Caelestia Shell
description: Кастомизация и управление Caelestia (Quickshell-шелл). Загружать при задачах про бар, лаунчер, тему шелла, transparency/blur, IPC-команды, шаблоны, scheme.json.
---

# Caelestia Shell (Quickshell)

## Расположение
- Шелл (системный QML): `/etc/xdg/quickshell/caelestia/` (пакет `caelestia-shell-git`).
- CLI: `/usr/bin/caelestia` (пакет `caelestia-cli`).
- Пользовательский конфиг: `~/.config/caelestia/shell.json` (JSON, живой перезагрузкой управляет `GlobalConfig`).
- Схема конфига: `/usr/lib/qt6/qml/Caelestia/Config/caelestia-config.qmltypes` (grep по нужному свойству).
- Состояние: `~/.local/state/caelestia/` (`scheme.json`, `wallpaper/path.txt`, `dots/` — шаблоны, `state.json`).
- Кэш: `~/.cache/caelestia/` (`imagecache`, `screenshots`).

## IPC (список команд)
```sh
caelestia shell -s              # все IPC-функции
caelestia shell drawers toggle launcher
caelestia shell notifs enableDnd / disableDnd / toggleDnd
caelestia shell gameMode enable / disable / toggle
caelestia shell toaster info "Заголовок" "Текст" "icon-name"
```
Больше: громкость/яркость/обои/MPRIS — там же в `-s`.

## Управление процессом
```sh
caelestia shell -d        # запустить detached
caelestia shell -r -d     # перезапустить
caelestia shell -k        # остановить
caelestia shell -l        # последние логи
```

## Темы и схема
- `scheme.json` генерируется Caelestia при смене обоев (`caelestia wallpaper -f <file>`), `smartScheme` в shell.json включает авто-режим.
- `~/.local/state/caelestia/dots/` — шаблоны для приложений (btop, foot, fish, hypr, vscode, zed и т.д.), `manifest.toml` описывает компоненты.
- Прозрачность: `appearance.transparency` (`enabled`, `base`, `layers`) в shell.json; блюр слоёв даёт Hyprland (`layer_rule blur`).
- Пользователь уже жаловался на чрезмерный блюр и прозрачность — менять аккуратно и спрашивать.

## Правила
- Системные QML не редактировать без нужды (обновления перезапишут); лучше shell.json или пользовательские скрипты.
- После правки shell.json перезапуск не нужен, но можно `caelestia shell -r -d` для гарантии.
- Слои в Hyprland: `caelestia-drawers`, `caelestia-background`, `caelestia-border-exclusion`, `quickshell`.
