#!/usr/bin/env bash
# Синхронизирует пользовательские конфиги в этот репозиторий.
# Запуск: ./sync-backup.sh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
HOME_DIR="${HOME}"

echo "==> Синхронизация ~/.config"
rsync -a --delete --max-size=5m \
    --exclude-from="$REPO_DIR/.rsync-exclude" \
    "$HOME_DIR/.config/" "$REPO_DIR/config/"

echo "==> Синхронизация shell-конфигов"
for f in .bashrc .bash_profile .bash_logout .zshrc .zprofile .profile .gitconfig; do
    [ -f "$HOME_DIR/$f" ] && cp -a "$HOME_DIR/$f" "$REPO_DIR/$f"
done

echo "==> Синхронизация ~/bin"
if [ -d "$HOME_DIR/bin" ]; then
    mkdir -p "$REPO_DIR/bin"
    rsync -a --delete "$HOME_DIR/bin/" "$REPO_DIR/bin/"
fi

echo "==> Синхронизация helper-скриптов из ~/.local/bin"
mkdir -p "$REPO_DIR/bin"
for f in ring-nexus ring-gravity ring-chaos android-devices android-mirror mirror-menu scrcpy-connect scrcpy-autorotate wm-mode keyring-unlock wallpaper-cycle mono-icons game-perf-tune asf-anticheat-guard caelestia-theme-sync fix-desktop-icons clockwork cava-smart-noise.sh; do
    [ -f "$HOME_DIR/.local/bin/$f" ] && cp -a "$HOME_DIR/.local/bin/$f" "$REPO_DIR/bin/"
done

echo "==> Синхронизация ~/.local/share (mirror-menu)"
mkdir -p "$REPO_DIR/local_share/applications" "$REPO_DIR/local_share/icons"
for f in applications/mirror-menu.desktop icons/android-mirror.svg; do
    [ -f "$HOME_DIR/.local/share/$f" ] && cp -a "$HOME_DIR/.local/share/$f" "$REPO_DIR/local_share/$f"
done

echo "==> Синхронизация etc_system (кроме машинно-зависимых fstab/hosts/makepkg.conf)"
while IFS= read -r -d '' f; do
    rel="${f#"$REPO_DIR/etc_system/"}"
    case "$rel" in
        fstab|hosts|makepkg.conf) continue ;;
    esac
    [ -f "/etc/$rel" ] && cp -a "/etc/$rel" "$f"
done < <(find "$REPO_DIR/etc_system" -type f -print0)

echo "==> Вычищаю секреты из dotfiles"
python3 - "$REPO_DIR" <<'PY'
import pathlib, re, sys

root = pathlib.Path(sys.argv[1])

# export VAR_KEY="literal"  ->  export VAR_KEY="__REDACTED__"
# ссылки вида "$(...)" и "${...}" оставляем как есть
assign = re.compile(r'(?m)^(export\s+[A-Za-z_]*(?:KEY|TOKEN|SECRET|PASSWORD)[A-Za-z_]*=)(["\'])(.*?)\2')
for name in ('.bashrc', '.zshrc', '.bash_profile', '.profile'):
    p = root / name
    if not p.exists():
        continue
    text = p.read_text()

    def repl(m):
        if '$(' in m.group(3) or '${' in m.group(3):
            return m.group(0)
        return m.group(1) + m.group(2) + '__REDACTED__' + m.group(2)

    new = assign.sub(repl, text)
    if new != text:
        p.write_text(new)
        print('  redacted:', name)

cfg = root / 'config/opencode/opencode.jsonc'
if cfg.exists():
    new = re.sub(r'("apiKey"\s*:\s*")[^"]*(")', r'\1__REDACTED__\2', cfg.read_text())
    cfg.write_text(new)

# Ultimaker account tokens in Cura config
for cura in root.glob('config/cura/*/cura.cfg'):
    text = cura.read_text()
    new = re.sub(r'("(?:access|refresh)_token"\s*:\s*")[^"]*(")', r'\1__REDACTED__\2', text)
    if new != text:
        cura.write_text(new)
        print('  redacted:', cura)
PY

echo "==> Готово. Проверь изменения: git -C \"$REPO_DIR\" status"
