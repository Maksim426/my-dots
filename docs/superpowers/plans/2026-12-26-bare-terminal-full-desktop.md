# Установка полного десктопа с сухого терминального Arch Linux — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** С чистого Arch Linux с одним TTY одной командой разворачивать полный десктоп Hyprland + Caelestia и получать актуальный репозиторий `my-dots` со списком программ и командами установки.

**Architecture:** Репозиторий `~/my-dots` — единственный источник правды. Сначала синхронизируем живые конфиги через `sync-backup.sh`, затем чиним `install.sh` (AUR-помощник, установка конфигов/shell-файлов, подстановка `$HOME`), нормализуем списки пакетов, добавляем `PROGRAMS.md` и обновляем `README.md`. Всё проверяется `bash -n`, `shellcheck` (если есть) и прогоном установщика в временном `$HOME` без пакетов и системы.

**Tech Stack:** Bash, Arch Linux (`pacman`, `yay-bin`, AUR), rsync, systemd, Hyprland/Caelestia.

**Spec:** `docs/superpowers/specs/2026-12-26-bare-terminal-full-desktop-design.md`

## Global Constraints

- Репозиторий-источник: `~/my-dots`; старый `~/arch-desktop` не трогать.
- Установщик запускается обычным пользователем (не root), сам использует `sudo`.
- Секреты и токены не коммитить; после `sync-backup.sh` проверить диф.
- Push в GitHub делать только если доступ восстановлен; иначе оставить локальный коммит и сообщить.
- Никаких интерактивных вопросов в установщике (`--noconfirm`, `--needed`).
- Поддерживать запуск как из клона (`./install.sh`), так и через `curl | bash`.

## Review Focus

- Существующие дефолтные `~/.bashrc`/`~/.bash_profile` из `/etc/skel` должны заменяться с бэкапом, а пользовательские `.zshrc`/`.bashrc` с секретами — сохраняться.
- После установки `yay-bin` установщик не должен пытаться ставить конфликтующий AUR-пакет `yay`.
- `local_share/applications/mirror-menu.desktop` после установки не должен содержать `/home/maksim` и ссылаться на существующую иконку.
- `sync-backup.sh` не должен закоммитить реальные ключи/токены.
- Запуск через `curl | bash` (пустой `BASH_SOURCE`) должен клонировать репозиторий и работать.
- Прогон `--no-packages --no-system --no-wallpapers` не должен вызывать `sudo`.

---

### Task 1: Синхронизировать живые dotfiles и зафиксировать дизайн

**Files:**
- Modify: содержимое `config/`, `bin/`, `local_share/`, `etc_system/`, shell-файлы (через `sync-backup.sh`)
- Create: `docs/superpowers/specs/2026-12-26-bare-terminal-full-desktop-design.md` (уже создан)

**Interfaces:**
- Consumes: текущие файлы в `$HOME`
- Produces: актуальное рабочее дерево `~/my-dots` и коммит синхронизации

- [ ] **Step 1: Прогнать синхронизацию**

Run: `cd ~/my-dots && ./sync-backup.sh`
Expected: скрипт завершается без ошибок, печатает этапы синхронизации и redaction.

- [ ] **Step 2: Проверить диф на секреты и мусор**

Run:
```bash
cd ~/my-dots
git status --short
git diff --stat
git diff -- config .bashrc .zshrc .bash_profile .profile | grep -nE '(api[_-]?key|token|secret|password)\s*[:=]\s*["'"'][^"'"']{8,}' -i || true
```
Expected: нет реальных ключей (только `__REDACTED__`/переменные), нет случайных больших профилей браузеров/приложений.

- [ ] **Step 3: Закоммитить синхронизацию и дизайн**

Run:
```bash
cd ~/my-dots
git add -A
git commit -m "Sync live dotfiles and add bare-terminal installer design"
```
Expected: коммит создан, `git status` чистый.

---

### Task 2: Доработать `install.sh` под чистый TTY → полный десктоп

**Files:**
- Modify: `install.sh`
- Modify: `local_share/applications/mirror-menu.desktop`
- Test: временный `$HOME` + мок-проверки (без установки пакетов)

**Interfaces:**
- Consumes: `pkglist.txt`, `aur_pkglist.txt`, `config/`, `bin/`, `local_share/`, `etc_system/`, `wallpapers/`
- Produces: `install.sh` с опциями `--no-packages`, `--only-packages`, `--no-wallpapers`, `--no-system`, `--help`; устанавливает `yay-bin`; копирует и адаптирует конфиги.

- [ ] **Step 1: Написать проверочный прогон в временном HOME (сначала падающий)**

Run:
```bash
TMP=$(mktemp -d)
mkdir -p "$TMP/.config" "$TMP/.local/share"
printf 'export MY_SECRET=keepme\n' > "$TMP/.zshrc"
cp /etc/skel/.bashrc "$TMP/.bashrc" 2>/dev/null || true
cd ~/my-dots
HOME="$TMP" ./install.sh --no-packages --no-system --no-wallpapers
test -f "$TMP/.config/hypr/hyprland.lua"
test -f "$TMP/.local/bin/android-mirror"
test -f "$TMP/.zprofile"
grep -q 'start-hyprland' "$TMP/.zprofile"
grep -q 'MY_SECRET=keepme' "$TMP/.zshrc"
! grep -R '/home/maksim' "$TMP/.config" "$TMP/.local" "$TMP/.zprofile" 2>/dev/null
! grep -q '/home/maksim' "$TMP/.local/share/applications/mirror-menu.desktop"
grep -q "Exec=$TMP/.local/bin/android-mirror" "$TMP/.local/share/applications/mirror-menu.desktop"
rm -rf "$TMP"
```
Expected до исправлений: падение минимум на `mirror-menu.desktop` / `/home/maksim` / `.zprofile` / сохранении секрета.

- [ ] **Step 2: Исправить `install.sh` — базовая часть и AUR-помощник**

В `install.sh`:
- В начале после определения `SUDO` проверить `command -v sudo` (иначе `die` с понятной подсказкой).
- В блоке установки `yay` собирать и ставить `yay-bin` из `https://aur.archlinux.org/yay-bin.git` (как сейчас), но не пытаться ставить пакет `yay` из списков: исключить `yay` и `yay-bin` из `ALL_PKGS`.
- При классификации пакетов (`pacman -Si`) и установке AUR исключать `yay`/`yay-bin`.
- После установки пакетов проверить наличие `start-hyprland` и вывести предупреждение, если его нет.

- [ ] **Step 3: Исправить копирование конфигов, `local_share` и shell-конфигов**

В `install.sh`:
- После копирования `local_share` заменять `/home/maksim` на `$HOME` в текстовых файлах `~/.local/share` (аналогично `config`/`bin`).
- В `local_share/applications/mirror-menu.desktop` поставить `Icon=android-mirror` (иконка лежит в `~/.local/share/icons/android-mirror.svg`) и `Exec=/home/maksim/.local/bin/android-mirror` (заменится на `$HOME` при установке).
- Заменить цикл по shell-файлам на логику:
  - `.zprofile`: если файла нет — скопировать; если есть и содержит `start-hyprland` — оставить; иначе сделать бэкап и дописать блок из репозитория.
  - `.bashrc`, `.bash_profile`, `.profile`, `.zshrc`: если файла нет — скопировать; если существующий совпадает с `/etc/skel/$f` (дефолтный скелет) — сделать бэкап и заменить на репозиторный; иначе оставить пользовательский файл и напечатать предупреждение.
  - Для всех устанавливаемых shell-файлов заменить `/home/maksim` на `$HOME`.

- [ ] **Step 4: Повторить проверочный прогон из Step 1**

Run: ту же команду из Step 1.
Expected: все проверки проходят, `$TMP/.bashrc` заменён на репозиторный (если был скелет), `$TMP/.zshrc` с секретом сохранён.

- [ ] **Step 5: Синтаксис и линт**

Run:
```bash
cd ~/my-dots
bash -n install.sh sync-backup.sh
command -v shellcheck >/dev/null && shellcheck install.sh sync-backup.sh || echo "shellcheck не установлен"
```
Expected: `bash -n` без ошибок; `shellcheck` без критичных ошибок (или сообщение, что не установлен).

- [ ] **Step 6: Коммит**

Run:
```bash
cd ~/my-dots
git add install.sh local_share/applications/mirror-menu.desktop
git commit -m "Make installer ready for bare Arch TTY full desktop setup"
```

---

### Task 3: Нормализовать списки пакетов, добавить `PROGRAMS.md` и обновить `README.md`

**Files:**
- Modify: `pkglist.txt`, `aur_pkglist.txt`
- Create: `PROGRAMS.md`
- Modify: `README.md`

**Interfaces:**
- Consumes: `pkglist.txt` (официальные), `aur_pkglist.txt` (AUR), `install.sh`
- Produces: чистые списки без дублей/конфликтов; документ с программами и командами установки; README с маршрутом «сухой TTY → полный десктоп».

- [ ] **Step 1: Проверить текущие списки на конфликты и недоступные пакеты**

Run:
```bash
cd ~/my-dots
comm -12 <(sort -u pkglist.txt) <(sort -u aur_pkglist.txt)
grep -nE '^(yay|komi-store)$' pkglist.txt aur_pkglist.txt
```
Expected: находятся дубли и `yay`/`komi-store`; `komi-store` отсутствует в AUR (актуальный пакет — `komi-store-bin`).

- [ ] **Step 2: Нормализовать `pkglist.txt` и `aur_pkglist.txt`**

Собрать объединение списков, заменить `komi-store` на `komi-store-bin`, удалить `yay` и `yay-bin`, разложить:
- `pkglist.txt` — только пакеты, для которых `pacman -Si <pkg>` успешен;
- `aur_pkglist.txt` — остальные, для которых пакет есть в AUR RPC (`https://aur.archlinux.org/rpc/v5/info`).
Отсортировать по алфавиту, без дублей.

Run:
```bash
cd ~/my-dots
comm -12 <(sort -u pkglist.txt) <(sort -u aur_pkglist.txt) | wc -l
while read -r p; do pacman -Si "$p" >/dev/null 2>&1 || echo "BAD repo: $p"; done < pkglist.txt
grep -nE '^(yay|yay-bin|komi-store)$' pkglist.txt aur_pkglist.txt || true
```
Expected: 0 дублей; `BAD repo` пусто; старых имён нет; `komi-store-bin` есть в `aur_pkglist.txt`.

- [ ] **Step 3: Создать `PROGRAMS.md`**

Структура:
- «Быстрый старт с голого Arch TTY»: подключение сети (`iwctl`), `pacman -Syu`, установка `git curl sudo`, создание пользователя/sudo — кратко, затем одна команда установщика (`bash -c "$(curl -fsSL ...)"` или `git clone && ./install.sh`).
- «Всё одной командой»: `./install.sh` и опции.
- Таблицы/списки по категориям с точными пакетами из списков и готовыми командами:
  - База и система (`sudo pacman -S --needed ...`: `base`, `base-devel`, `linux`, `linux-firmware`, `sudo`, `networkmanager`, `pipewire*`, `bluez*`, `zsh`, `git`, `curl`, ...).
  - Hyprland + Caelestia (`hyprland`, `caelestia-shell-git`, `quickshell-git`, `xdg-desktop-portal-hyprland`, `uwsm`, `grim`, `slurp`, `hyprpicker`, `hyprdynamicmonitors-bin`, ...).
  - Терминалы и CLI (`kitty`, `foot`, `zsh`, `starship`, `btop`, `fastfetch`, `eza`, `bat`, `zoxide`, `jq`, `micro`, `nano`, `vim`, `lazygit`, ...).
  - Разработка (`code`, `vscodium-bin`, `jetbrains-toolbox`, `python-pip`, `python-pipx`, `npm`, `jdk17-openjdk`, `android-tools`, `android-udev`, `arduino-cli`, `arduino-ide-bin`, `ccache`, `gcc`/`base-devel`, ...).
  - AI-инструменты (`ollama`, `opencode-bin`, `claude-code`, `gemini-cli`, `kimi-code`, `qwen-code-bin`, `open-interpreter` и др. из списка, если есть).
  - Браузеры, офис, графика (`firefox`, `google-chrome`, `libreoffice-fresh`, `gimp`, `pinta`, `imagemagick`, `zathura`, `obs-studio`, `blender`? — только то, что реально есть в списках/установлено).
  - Android/телефон (`scrcpy`, `android-tools`, `android-udev`, `usbmuxd`, `cage`, `waydroid` при наличии, скрипты `android-mirror`, `scrcpy-connect`).
  - Медиа, печать, железо, VPN/сеть, игры/утилиты (`mpv`? проверить список, `cava`, `system-config-printer`, `sane-airscan`, `simple-scan`, `canon-pixma-gseries-tool`, `openrgb`, `amneziawg-tools`, `v2ray`, `v2rayn-bin`, `steam`, `gamemode`, `mangohud`, `timeshift`, `flatpak`, `rclone`, ...).
- Для каждой категории — отдельная команда `sudo pacman -S --needed ...` и `yay -S --needed ...`; всё должно быть проверяемо по спискам.

- [ ] **Step 4: Проверить `PROGRAMS.md`**

Run:
```bash
cd ~/my-dots
# каждое имя пакета, упомянутое в PROGRAMS.md в обратных кавычках, должно встречаться в списках
python3 - <<'PY'
import re, pathlib
lists = set((pathlib.Path('pkglist.txt').read_text() + '\n' + pathlib.Path('aur_pkglist.txt').read_text()).split())
text = pathlib.Path('PROGRAMS.md').read_text()
names = set(re.findall(r'`([a-z0-9][a-z0-9._+-]*)`', text))
skip = {'pacman','yay','git','curl','sudo','bash','zsh','iwctl','flathub','flatpak','install','sh'}
bad = sorted(n for n in names - skip if n not in lists and not n.startswith('.'))
print('unknown backtick names:', bad)
PY
```
Expected: `unknown backtick names: []` (или только команды/пути, не пакеты; при необходимости поправить список/документ).

- [ ] **Step 5: Обновить `README.md`**

Добавить/актуализировать:
- путь «чистый Arch TTY → полный десктоп» по шагам (сеть, `git`/`curl`, одна команда установки);
- ссылку на `PROGRAMS.md`;
- что установщик ставит `yay-bin`, исправляет пути `$HOME`, сохраняет пользовательские shell-конфиги, поддерживает `--no-packages`/`--only-packages`/`--no-wallpapers`/`--no-system`;
- примечание про push/секреты.

- [ ] **Step 6: Коммит**

Run:
```bash
cd ~/my-dots
git add pkglist.txt aur_pkglist.txt PROGRAMS.md README.md
git commit -m "Normalize package lists and document bare-terminal full desktop install"
```

---

### Task 4: Финальная проверка и попытка push

**Files:**
- Verify: `install.sh`, `sync-backup.sh`, `PROGRAMS.md`, `README.md`, git state

**Interfaces:**
- Consumes: все изменения Tasks 1–3
- Produces: проверенный репозиторий и отчёт о push

- [ ] **Step 1: Финальные проверки**

Run:
```bash
cd ~/my-dots
bash -n install.sh sync-backup.sh
./install.sh --help | head -20
TMP=$(mktemp -d)
HOME="$TMP" ./install.sh --no-packages --no-system --no-wallpapers
test -f "$TMP/.config/hypr/hyprland.lua" && test -f "$TMP/.zprofile" && test -f "$TMP/.local/bin/mirror-menu"
rm -rf "$TMP"
git status --short
git log --oneline -5
```
Expected: синтаксис ок, help печатает опции, временный прогон успешен, рабочее дерево чистое.

- [ ] **Step 2: Попытка push**

Run:
```bash
cd ~/my-dots
git push origin main
```
Expected: либо успешный push, либо ошибка аутентификации GitHub. При ошибке не менять remote и сообщить пользователю, что коммиты готовы локально и нужен `gh auth login` (или `git push` вручную).
