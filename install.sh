#!/usr/bin/env bash
# =============================================================================
#  Maksim426/my-dots — установщик Arch Linux + Hyprland + Caelestia
#
#  Запуск одной командой (свежий Arch, нужен curl):
#    bash -c "$(curl -fsSL https://raw.githubusercontent.com/Maksim426/my-dots/main/install.sh)"
#
#  Или из клона репозитория:
#    git clone https://github.com/Maksim426/my-dots.git
#    cd my-dots && ./install.sh
#
#  Запускать ОБЫЧНЫМ пользователем (не через sudo) — sudo скрипт вызовет сам.
# =============================================================================
set -Eeuo pipefail

REPO_URL="${DOTS_REPO_URL:-https://github.com/Maksim426/my-dots.git}"
PACMAN_CONF="${DOTS_PACMAN_CONF:-/etc/pacman.conf}"
INSTALL_DIR="${DOTS_INSTALL_DIR:-$HOME/.local/share/my-dots}"
DO_PACKAGES=1
DO_CONFIGS=1
DO_WALLPAPERS=1
DO_SYSTEM=1
HYPR_MISSING=0
FAILED_PKGS=()

usage() {
    cat <<'EOF'
Использование: ./install.sh [опции]

  --no-packages    не устанавливать пакеты (только конфиги/скрипты)
  --only-packages  установить только пакеты
  --no-wallpapers  не копировать обои (~755 МБ)
  --no-system      не трогать /etc, systemd, bluetooth, автологин
  -h, --help       эта справка
EOF
}

for arg in "$@"; do
    case "$arg" in
        --no-packages)   DO_PACKAGES=0 ;;
        --only-packages) DO_CONFIGS=0; DO_WALLPAPERS=0; DO_SYSTEM=0 ;;
        --no-wallpapers) DO_WALLPAPERS=0 ;;
        --no-system)     DO_SYSTEM=0 ;;
        -h|--help)       usage; exit 0 ;;
        *) echo "Неизвестная опция: $arg" >&2; usage; exit 1 ;;
    esac
done

die() { echo "ОШИБКА: $*" >&2; exit 1; }
log() { echo; echo "==> $*"; }

escape_sed_repl() { printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'; }

# Заменяет /home/maksim на реальный $HOME только в одном конкретном
# текстовом файле получателя (никогда не рекурсируя по ~/.local/...).
rewrite_home() {
    local file="$1" repl
    [[ -f "$file" && ! -L "$file" ]] || return 0
    grep -qI -- "/home/maksim" "$file" 2>/dev/null || return 0
    repl="$(escape_sed_repl "$HOME")"
    sed -i "s|/home/maksim|$repl|g" "$file"
}

enable_multilib() {
    local conf="$PACMAN_CONF"
    [[ -f "$conf" ]] || return 0
    if grep -qE '^[[:space:]]*\[multilib\]' "$conf"; then
        return 0
    fi
    log "Включение репозитория multilib в $conf"
    if grep -qE '^[[:space:]]*#\[multilib\]' "$conf"; then
        sudo sed -i '/^[[:space:]]*#\[multilib\]/,/^[[:space:]]*#Include/ s/^[[:space:]]*#//' "$conf"
    else
        printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' | sudo tee -a "$conf" >/dev/null
    fi
}

# --- Не запускаем от root: если запустили через sudo — перезапускаемся от юзера
if [[ $EUID -eq 0 ]]; then
    if [[ -n "${SUDO_USER:-}" && -f "${BASH_SOURCE[0]:-}" ]]; then
        exec sudo -u "$SUDO_USER" -H bash "${BASH_SOURCE[0]}" "$@"
    fi
    die "Запускай скрипт обычным пользователем (без sudo и не от root)."
fi

TARGET_USER="$(id -un)"
TARGET_HOME="${HOME:-$(getent passwd "$TARGET_USER" | cut -d: -f6)}"
[[ -n "$TARGET_HOME" ]] || die "Не удалось определить домашний каталог."
export HOME="$TARGET_HOME"

SUDO="sudo"
SUDO_KEEPALIVE_PID=""
cleanup() {
    [[ -n "$SUDO_KEEPALIVE_PID" ]] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
}
trap cleanup EXIT

start_sudo_keepalive() {
    command -v sudo >/dev/null || die "Нужен sudo."
    sudo -v || die "Не удалось получить права sudo."
    ( while true; do sudo -n true 2>/dev/null; sleep 50; done ) &
    SUDO_KEEPALIVE_PID=$!
}


# =============================================================================
#  1. Базовые пакеты и AUR-помощник yay
# =============================================================================
if (( DO_PACKAGES )); then
    command -v pacman >/dev/null || die "Этот установщик рассчитан на Arch Linux (нет pacman)."
    start_sudo_keepalive
    enable_multilib

    log "Обновление системы и установка base-devel, git, curl"
    sudo pacman -Sy --noconfirm --needed archlinux-keyring
    sudo pacman -Syu --noconfirm --needed base-devel git curl

    if ! command -v yay >/dev/null; then
        log "Сборка и установка yay (AUR)"
        YAY_TMP="$(mktemp -d /tmp/yay-build.XXXXXX)"
        git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$YAY_TMP"
        ( cd "$YAY_TMP" && makepkg -si --noconfirm )
        rm -rf "$YAY_TMP"
    fi
fi

# =============================================================================
#  2. Исходники репозитория (clone, если запущено через curl)
# =============================================================================
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/sync-backup.sh" && -f "$SCRIPT_DIR/pkglist.txt" ]]; then
    SRC="$SCRIPT_DIR"
else
    command -v git >/dev/null || die "Нужен git (запусти без --no-packages)."
    if [[ -d "$INSTALL_DIR/.git" ]]; then
        log "Обновление репозитория в $INSTALL_DIR"
        git -C "$INSTALL_DIR" pull --ff-only || echo "  (не удалось обновить, использую локальную копию)"
    else
        log "Клонирование $REPO_URL в $INSTALL_DIR"
        mkdir -p "$(dirname "$INSTALL_DIR")"
        git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
    fi
    SRC="$INSTALL_DIR"
fi

# =============================================================================
#  3. Установка пакетов из pkglist.txt + aur_pkglist.txt
# =============================================================================
if (( DO_PACKAGES )); then
    mapfile -t ALL_PKGS < <(
        cat "$SRC/pkglist.txt" "$SRC/aur_pkglist.txt" \
        | sed -e 's/#.*//' -e 's/[[:space:]]//g' \
        | awk 'NF && !seen[$0]++' \
        | grep -vxE 'yay|yay-bin'
    )
    REPO_PKGS=()
    AUR_PKGS=()
    for p in "${ALL_PKGS[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then
            REPO_PKGS+=("$p")
        else
            AUR_PKGS+=("$p")
        fi
    done

    log "Официальные пакеты: ${#REPO_PKGS[@]}"
    if ((${#REPO_PKGS[@]})); then
        if ! sudo pacman -S --needed --noconfirm "${REPO_PKGS[@]}"; then
            echo "  Пакетный транзакция не прошла целиком — ставлю по одному..."
            for p in "${REPO_PKGS[@]}"; do
                sudo pacman -S --needed --noconfirm "$p" || FAILED_PKGS+=("$p")
            done
        fi
    fi

    log "AUR-пакеты: ${#AUR_PKGS[@]}"
    if ((${#AUR_PKGS[@]})); then
        if ! yay -S --needed --noconfirm \
                --answerclean None --answerdiff None --answeredit None \
                --mflags "--skippgpcheck" "${AUR_PKGS[@]}"; then
            echo "  AUR-транзакция не прошла целиком — ставлю по одному..."
            for p in "${AUR_PKGS[@]}"; do
                yay -S --needed --noconfirm \
                    --answerclean None --answerdiff None --answeredit None \
                    --mflags "--skippgpcheck" "$p" || FAILED_PKGS+=("$p")
            done
        fi
    fi

    if ! command -v start-hyprland >/dev/null 2>&1; then
        HYPR_MISSING=1
        echo "ВНИМАНИЕ: start-hyprland не найден — Hyprland не установлен (или не попал в PATH)." >&2
        echo "          Автологин на tty1 настроен не будет. Поставь Hyprland и повтори: ./install.sh --no-packages" >&2
    fi
fi

# =============================================================================
#  4. Конфиги, скрипты, обои
# =============================================================================
if (( DO_CONFIGS )); then
    STAMP="$(date +%Y%m%d-%H%M%S)"
    BACKUP="$HOME/.config-backup-$STAMP"

    log "Бэкап существующих конфигов в $BACKUP"
    mkdir -p "$BACKUP/.config"
    shopt -s nullglob
    for item in "$SRC/config"/* "$SRC/config"/.[!.]*; do
        rel="${item#"$SRC/config/"}"
        if [[ -e "$HOME/.config/$rel" || -L "$HOME/.config/$rel" ]]; then
            mkdir -p "$BACKUP/.config/$(dirname "$rel")"
            cp -a "$HOME/.config/$rel" "$BACKUP/.config/$rel"
        fi
    done
    shopt -u nullglob

    log "Копирование конфигов в ~/.config"
    mkdir -p "$HOME/.config"
    cp -a "$SRC/config/." "$HOME/.config/"

    # Заменяем жёстко прописанный /home/maksim на реальный $HOME в текстовых файлах
    log "Адаптация путей под пользователя $TARGET_USER"
    while IFS= read -r -d '' f; do
        rel="${f#"$SRC/config/"}"
        rewrite_home "$HOME/.config/$rel"
    done < <(grep -rIlZ -- "/home/maksim" "$SRC/config" 2>/dev/null || true)

    # Абсолютные симлинги с /home/maksim -> $HOME
    while IFS= read -r -d '' l; do
        rel="${l#"$SRC/config/"}"
        dst="$HOME/.config/$rel"
        target="$(readlink "$l" || true)"
        case "$target" in
            /home/maksim/*) ln -sfn "$HOME/${target#/home/maksim/}" "$dst" ;;
        esac
    done < <(find "$SRC/config" -type l -print0 2>/dev/null || true)

    log "Копирование скриптов в ~/.local/bin"
    if [[ -d "$SRC/bin" ]]; then
        mkdir -p "$HOME/.local/bin"
        cp -a "$SRC/bin/." "$HOME/.local/bin/"
        find "$HOME/.local/bin" -maxdepth 1 -type f -exec chmod +x {} + 2>/dev/null || true
        while IFS= read -r -d '' f; do
            rel="${f#"$SRC/bin/"}"
            rewrite_home "$HOME/.local/bin/$rel"
        done < <(grep -rIlZ -- "/home/maksim" "$SRC/bin" 2>/dev/null || true)
    fi

    log "Копирование ~/.local/share (ярлыки mirror-menu)"
    if [[ -d "$SRC/local_share" ]]; then
        mkdir -p "$HOME/.local/share"
        cp -a "$SRC/local_share/." "$HOME/.local/share/"
        while IFS= read -r -d '' f; do
            rel="${f#"$SRC/local_share/"}"
            rewrite_home "$HOME/.local/share/$rel"
        done < <(grep -rIlZ -- "/home/maksim" "$SRC/local_share" 2>/dev/null || true)
    fi

    # Shell-конфиги: дефолтные файлы из /etc/skel заменяем с бэкапом,
    # пользовательские (например, с API-ключами) не трогаем.
    log "Shell-конфиги"
    is_skeleton_file() {
        local name="$1"
        [[ -f "/etc/skel/$name" ]] && cmp -s "$HOME/$name" "/etc/skel/$name"
    }
    for f in .bashrc .bash_profile .profile .zshrc .zprofile; do
        [[ -f "$SRC/$f" ]] || continue
        dst="$HOME/$f"
        if [[ "$f" == ".zprofile" ]]; then
            if [[ ! -e "$dst" ]]; then
                cp -a "$SRC/$f" "$dst"
                rewrite_home "$dst"
                echo "  ~/$f установлен"
            elif grep -q 'start-hyprland' "$dst"; then
                echo "  ~/$f уже запускает Hyprland — оставляю"
            else
                cp -a "$dst" "$dst.bak-$STAMP"
                { printf '\n# --- my-dots: запуск Hyprland на tty1 ---\n'; cat "$SRC/$f"; } >> "$dst"
                rewrite_home "$dst"
                echo "  ~/$f дополнен (бэкап: $dst.bak-$STAMP)"
            fi
        elif [[ ! -e "$dst" ]]; then
            cp -a "$SRC/$f" "$dst"
            rewrite_home "$dst"
            echo "  ~/$f установлен"
        elif is_skeleton_file "$f"; then
            cp -a "$dst" "$dst.bak-$STAMP"
            cp -a "$SRC/$f" "$dst"
            rewrite_home "$dst"
            echo "  ~/$f заменён (бэкап: $dst.bak-$STAMP)"
        else
            echo "  ~/$f уже есть (пользовательский) — оставляю"
        fi
    done

    for f in .bash_logout .gitconfig; do
        [[ -f "$SRC/$f" ]] || continue
        if [[ ! -e "$HOME/$f" ]]; then
            cp -a "$SRC/$f" "$HOME/$f"
            rewrite_home "$HOME/$f"
            echo "  ~/$f установлен"
        else
            echo "  ~/$f уже есть — оставляю"
        fi
    done
fi

if (( DO_WALLPAPERS )); then
    if [[ -d "$SRC/wallpapers" ]]; then
        log "Копирование обоев в ~/Pictures/Wallpapers"
        mkdir -p "$HOME/Pictures/Wallpapers"
        cp -an "$SRC/wallpapers/." "$HOME/Pictures/Wallpapers/" 2>/dev/null || true
    fi
fi

# =============================================================================
#  5. Системные файлы, сервисы, автологин
# =============================================================================
if (( DO_SYSTEM )); then
    start_sudo_keepalive

    log "Копирование системных файлов из etc_system (fstab/hosts/makepkg.conf пропускаются)"
    if [[ -d "$SRC/etc_system" ]]; then
        while IFS= read -r -d '' f; do
            rel="${f#"$SRC/etc_system/"}"
            case "$rel" in
                fstab|hosts|makepkg.conf) continue ;;
            esac
            sudo install -Dm644 "$f" "/etc/$rel"
        done < <(find "$SRC/etc_system" -type f -print0)
    fi

    log "Bluetooth: AutoEnable=true и запуск службы"
    if [[ -f /etc/bluetooth/main.conf ]]; then
        sudo sed -i -E 's/^#?AutoEnable=.*/AutoEnable=true/' /etc/bluetooth/main.conf
    fi
    sudo systemctl enable --now bluetooth.service 2>/dev/null || true
    sudo systemctl enable --now NetworkManager.service 2>/dev/null || true

    log "Автологин на tty1 и запуск Hyprland"
    if (( HYPR_MISSING )) || ! command -v start-hyprland >/dev/null 2>&1; then
        echo "  Пропускаю автологин: start-hyprland не найден (иначе tty1 не смог бы войти)."
        echo "  После установки hyprland выполни: ./install.sh --no-packages"
    else
        sudo install -d /etc/systemd/system/getty@tty1.service.d
        printf '[Service]\nExecStart=\nExecStart=-/usr/bin/agetty --autologin %s --noclear --noissue --nohints --noreset - %%TERM\n' "$TARGET_USER" \
            | sudo tee /etc/systemd/system/getty@tty1.service.d/autologin.conf >/dev/null
        sudo systemctl daemon-reload
        sudo systemctl enable getty@tty1.service 2>/dev/null || true
    fi

    if [[ -x /usr/bin/zsh ]]; then
        sudo chsh -s /usr/bin/zsh "$TARGET_USER" 2>/dev/null || true
    fi

    log "Команда Caelestia-save (перезапуск установщика из репозитория)"
    chmod +x "$SRC/install.sh" "$SRC/sync-backup.sh" 2>/dev/null || true
    sudo rm -f /usr/local/bin/Caelestia-save
    printf '#!/usr/bin/env bash\nif [[ $# -eq 0 ]]; then set -- --no-packages; fi\nexec "%s/install.sh" "$@"\n' "$SRC" | sudo tee /usr/local/bin/Caelestia-save >/dev/null
    sudo chmod +x /usr/local/bin/Caelestia-save

    log "Пользовательские systemd-юниты"
    systemctl --user daemon-reload 2>/dev/null || true
    for unit in caelestia-theme-sync.path fix-desktop-icons.path caelestia-lock.service; do
        if [[ -f "$HOME/.config/systemd/user/$unit" ]]; then
            systemctl --user enable "$unit" 2>/dev/null || true
        fi
    done
fi

log "Готово"
if ((${#FAILED_PKGS[@]})); then
    echo "Не установились пакеты (${#FAILED_PKGS[@]}): ${FAILED_PKGS[*]}"
    echo "Их можно поставить вручную позже: yay -S <пакет>"
fi
cat <<EOF

Что дальше:
  • Перезагрузи систему — на tty1 автоматически запустится Hyprland + Caelestia.
  • Или перезайди в сессию и выполни: hyprctl reload && caelestia shell -r -d
  • Обновить конфиги из репозитория: Caelestia-save (или ./install.sh --no-packages)
  • Сохранить текущие конфиги обратно в репозиторий: ./sync-backup.sh
  • Секреты (API-ключи) в репо вычищены — при необходимости впиши свои в ~/.zshrc / ~/.config/opencode/opencode.jsonc
EOF
