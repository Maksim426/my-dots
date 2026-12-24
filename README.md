# Caelestia Arch Linux Environment

Персональная сборка **Arch Linux + Hyprland + Caelestia (Quickshell)**:
конфиги, скрипты, системные правки, обои и списки пакетов. Ставится на чистый
Arch Linux одной командой.

## 🚀 Установка одной командой

На свежем Arch Linux (запускать **обычным пользователем**, не через `sudo`):

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Maksim426/my-dots/main/install.sh)"
```

Если `curl` ещё не установлен:

```bash
sudo pacman -Sy --noconfirm curl && bash -c "$(curl -fsSL https://raw.githubusercontent.com/Maksim426/my-dots/main/install.sh)"
```

Альтернатива — из клона репозитория:

```bash
git clone https://github.com/Maksim426/my-dots.git ~/my-dots
cd ~/my-dots && ./install.sh
```

После установки перезагрузи систему: на `tty1` автоматически войдёт твой
пользователь и запустит Hyprland + Caelestia.

### Что делает установщик

1. Обновляет систему (`pacman -Syu`) и ставит `base-devel`, `git`, `curl`.
2. Собирает и устанавливает AUR-помощник `yay`, если его нет.
3. Ставит пакеты из `pkglist.txt` (официальные) и `aur_pkglist.txt` (AUR);
   при сбое пакетной транзакции повторяет установку по одному пакету.
4. Делает бэкап существующих конфигов в `~/.config-backup-<дата>` и
   копирует `config/` в `~/.config/`, `bin/` в `~/.local/bin/`,
   `local_share/` в `~/.local/share/`, обои в `~/Pictures/Wallpapers/`.
5. Подставляет реальный `$HOME` вместо `/home/maksim` в конфигах и симлинках.
6. Копирует системные файлы из `etc_system/` (кроме машинно-зависимых
   `fstab`, `hosts`, `makepkg.conf`), включает `bluetooth` (`AutoEnable=true`)
   и `NetworkManager`, настраивает автологин на `tty1`.
7. Регистрирует команду `Caelestia-save` для повторного применения конфигов.

### Опции установщика

```text
./install.sh --no-packages     только конфиги и скрипты, без пакетов
./install.sh --only-packages   только пакеты
./install.sh --no-wallpapers   не копировать обои (~755 МБ)
./install.sh --no-system       не трогать /etc, systemd, bluetooth, автологин
./install.sh --help
```

## 🔄 Обновление и бэкап

- `Caelestia-save` — повторно применить конфиги из репозитория
  (то же самое: `./install.sh --no-packages`).
- `./sync-backup.sh` — синхронизировать текущие `~/.config`, shell-конфиги,
  `~/bin`, helper-скрипты, `local_share` и `etc_system` обратно в репозиторий
  с автоматической чисткой секретов.

## 📦 Что входит в сборку

| Путь | Описание |
| --- | --- |
| `config/` | пользовательские конфиги (`~/.config`): Hyprland (Lua), Caelestia, терминалы, GTK, opencode и др. |
| `etc_system/` | системные правки (`/etc`): правила udev, кастомизация Nexus/Caelestia |
| `bin/` | скрипты в `~/.local/bin` (тема, ring-remote, android-mirror, scrcpy, wm-mode и т.д.) |
| `local_share/` | `.desktop`-ярлыки и иконки |
| `wallpapers/` | кураторская коллекция обоев |
| `pkglist.txt` | официальные пакеты pacman |
| `aur_pkglist.txt` | пакеты AUR |
| `install.sh` | установщик «одной командой» |
| `sync-backup.sh` | бэкап текущих конфигов в репозиторий |

## 🔐 Секреты

В репозитории **нет** API-ключей, токенов и паролей: `sync-backup.sh`
вычищает их (`__REDACTED__`), а профили браузеров/приложений и
`config/rustdesk`, `config/gh/hosts.yml`, `config/rclone` исключены.
После установки при необходимости впиши свои ключи в `~/.zshrc`
(`COARENA_API_KEY`) и `~/.config/opencode/opencode.jsonc`.
