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
for f in ring-nexus ring-gravity ring-chaos android-devices android-mirror mirror-menu scrcpy-connect scrcpy-autorotate wm-mode keyring-unlock wallpaper-cycle mono-icons game-perf-tune asf-anticheat-guard caelestia-theme-sync fix-desktop-icons clockwork cava-smart-noise.sh mouse-side-buttons mpvpaper-autopause antigravity bionic-window capture-launch.sh; do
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

# VAR_KEY=... (с export или без; в кавычках или без) -> __REDACTED__
# Ссылки вида "$(...)" и "${...}" оставляем как есть.
secret_name = r'[A-Za-z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD|PASSWD)[A-Za-z0-9_]*'
assign = re.compile(
    r'(?m)^([ \t]*(?:export[ \t]+)?' + secret_name + r'=)'
    r'(?:"([^"\n]*)"|\'([^\'\n]*)\'|([^\s#;]+))'
)

def redact_assignment(text):
    def repl(m):
        if m.group(2) is not None:
            quote, val = '"', m.group(2)
        elif m.group(3) is not None:
            quote, val = "'", m.group(3)
        else:
            quote, val = '', m.group(4)
        if '$(' in val or '${' in val or val == '__REDACTED__':
            return m.group(0)
        return m.group(1) + quote + '__REDACTED__' + quote
    return assign.sub(repl, text)

for name in ('.bashrc', '.zshrc', '.bash_profile', '.profile', '.zprofile'):
    p = root / name
    if not p.exists():
        continue
    text = p.read_text(errors='replace')
    new = redact_assignment(text)
    if new != text:
        p.write_text(new)
        print('  redacted:', name)

# gitconfig: ключи вида oauth-token = ..., token = ..., password = ...
git_assign = re.compile(
    r'(?im)^([ \t]*[A-Za-z0-9_-]*(?:KEY|TOKEN|SECRET|PASSWORD|PASSWD)[A-Za-z0-9_-]*[ \t]*=[ \t]*)(\S.*)$'
)
for name in ('.gitconfig',):
    p = root / name
    if not p.exists():
        continue
    text = p.read_text(errors='replace')

    def git_repl(m):
        val = m.group(2)
        if '$(' in val or '${' in val or val == '__REDACTED__':
            return m.group(0)
        return m.group(1) + '__REDACTED__'

    new = git_assign.sub(git_repl, text)
    if new != text:
        p.write_text(new)
        print('  redacted:', name)

cfg = root / 'config/opencode/opencode.jsonc'
if cfg.exists():
    text = cfg.read_text(errors='replace')
    new = re.sub(r'("apiKey"\s*:\s*")[^"]*(")', r'\1__REDACTED__\2', text)
    if new != text:
        cfg.write_text(new)
        print('  redacted:', cfg.relative_to(root))

# Ultimaker account tokens in Cura config
for cura in root.glob('config/cura/*/cura.cfg'):
    text = cura.read_text(errors='replace')
    new = re.sub(r'("(?:access|refresh)_token"\s*:\s*")[^"]*(")', r'\1__REDACTED__\2', text)
    if new != text:
        cura.write_text(new)
        print('  redacted:', cura.relative_to(root))

# Fail-closed: известные форматы токенов не должны оставаться в репозитории.
token_patterns = [
    ('opencode', re.compile(rb'oc_sk_[A-Za-z0-9_-]{10,}')),
    ('openai/anthropic', re.compile(rb'(?<![A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}')),
    ('google', re.compile(rb'AIza[0-9A-Za-z_-]{20,}')),
    ('github', re.compile(rb'(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}')),
    ('aws', re.compile(rb'AKIA[0-9A-Z]{16}')),
    ('slack', re.compile(rb'xox[baprs]-[A-Za-z0-9-]{10,}')),
    ('huggingface', re.compile(rb'(?<![A-Za-z0-9])hf_[A-Za-z0-9]{20,}')),
    ('gitlab', re.compile(rb'glpat-[A-Za-z0-9_-]{15,}')),
    ('private key', re.compile(rb'-----BEGIN [A-Z ]*PRIVATE KEY-----')),
]
skip_dirs = {'.git', '.superpowers', 'node_modules', '.venv', 'venv', '__pycache__', 'wallpapers'}
placeholders = (b'placeholder', b'example', b'dummy', b'not-a-key', b'xxxx')
leaks = []
for p in root.rglob('*'):
    if any(part in skip_dirs for part in p.parts):
        continue
    if not p.is_file() or p.is_symlink():
        continue
    try:
        if p.stat().st_size > 5_000_000:
            continue
        data = p.read_bytes()
    except OSError:
        continue
    for kind, rx in token_patterns:
        m = rx.search(data)
        if not m:
            continue
        ctx = data[max(0, m.start() - 20):m.end() + 20].lower()
        if any(mark in ctx for mark in placeholders):
            continue
        leaks.append((p.relative_to(root), kind))
        break
if leaks:
    print('ОШИБКА: найдены похожие на реальные секреты (значения скрыты):', file=sys.stderr)
    for path, kind in leaks:
        print(f'  {path} ({kind})', file=sys.stderr)
    sys.exit(1)
PY

echo "==> Готово. Проверь изменения: git -C \"$REPO_DIR\" status"
