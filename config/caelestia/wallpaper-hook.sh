#!/bin/bash
# Хук Caelestia: при выборе видео-обоев запускает mpvpaper (живой фон),
# при выборе статичных — останавливает mpvpaper и возвращает фон в шелл.
#
# Видео при первом выборе пережимается в 1080p/24fps (аппаратно через VAAPI):
# композитору дешевле рисовать каждый кадр, GPU не греется, вентилятор тише.
set -u

STATE_DIR="$HOME/.local/state/caelestia"
SHELL_CFG="$HOME/.config/caelestia/shell.json"
LOG_FILE="$STATE_DIR/wallpaper-hook.log"
CACHE_DIR="$HOME/.cache/caelestia/video-wallpapers"
mkdir -p "$STATE_DIR" "$CACHE_DIR"

exec >>"$LOG_FILE" 2>&1
echo "--- $(date '+%F %T') hook start"

WALL="${WALLPAPER_PATH:-}"
if [ -z "$WALL" ] && [ -r "$STATE_DIR/wallpaper/path.txt" ]; then
    WALL="$(cat "$STATE_DIR/wallpaper/path.txt")"
fi
echo "wallpaper: ${WALL:-<none>}"

notify() {
    command -v notify-send >/dev/null && notify-send -a "Обои" "$@" 2>/dev/null || true
}

stop_mpvpaper() {
    # Разбудить, если процесс был на паузе (SIGSTOP), и только потом завершить
    pkill -CONT -x mpvpaper 2>/dev/null || true
    pkill -x mpvpaper 2>/dev/null || true
    # Дать композитору отпустить слои
    sleep 0.3
}

set_shell_wallpaper_enabled() {
    python3 - "$SHELL_CFG" "$1" <<'PY'
import json
import os
import sys
import tempfile

cfg_path, enabled = sys.argv[1], sys.argv[2] == "1"

with open(cfg_path) as f:
    cfg = json.load(f)

bg = cfg.setdefault("background", {})
bg["wallpaperEnabled"] = enabled

fd, tmp = tempfile.mkstemp(dir=os.path.dirname(cfg_path), prefix=".shell-", suffix=".json")
try:
    with os.fdopen(fd, "w") as f:
        json.dump(cfg, f, indent=4, ensure_ascii=False)
        f.write("\n")
    os.replace(tmp, cfg_path)
except BaseException:
    os.unlink(tmp)
    raise
PY
    echo "shell wallpaperEnabled=$1"
}

# Возвращает путь к оптимизированной копии (создаёт при необходимости).
optimized_video() {
    local src="$1"
    local key out info w h rate num den fps

    key="$(printf '%s|%s|%s' "$src" "$(stat -c '%s-%Y' "$src" 2>/dev/null)" "wall1080p24" | sha256sum | cut -c1-16)"
    out="$CACHE_DIR/${key}.mp4"

    if [ -s "$out" ]; then
        echo "$out"
        return 0
    fi

    info="$(ffprobe -v error -select_streams v:0 \
        -show_entries stream=width,height,r_frame_rate -of default=nw=1:nk=1 "$src" 2>/dev/null | tr '\n' ' ')"
    read -r w h rate <<<"$info"
    num="${rate%%/*}"; den="${rate##*/}"
    if [ -n "$num" ] && [ -n "$den" ] && [ "$den" != "0" ]; then
        fps=$((num / den))
    else
        fps=30
    fi
    echo "source: ${w}x${h} @ ${fps}fps" >&2

    # Уже лёгкое видео — просто копируем, без перекодирования.
    if [ -n "${w:-}" ] && [ -n "${h:-}" ] && [ "$h" -le 1080 ] && [ "$fps" -le 24 ]; then
        echo "already small, copying" >&2
        cp --reflink=auto "$src" "$out" && { echo "$out"; return 0; }
    fi

    # Целевые размеры: длинная сторона 1920 (или 1200 по высоте для портретных).
    local tw th
    if [ "$w" -ge "$h" ]; then
        tw=1920; th=$(( h * 1920 / w )); th=$(( th / 2 * 2 ))
    else
        th=1200; tw=$(( w * 1200 / h )); tw=$(( tw / 2 * 2 ))
    fi
    [ "$tw" -ge 2 ] || tw=2
    [ "$th" -ge 2 ] || th=2
    echo "optimizing $src -> ${tw}x${th}@24" >&2
    notify "Оптимизирую видео под обои (один раз)…"

    # Аппаратное декодирование/кодирование через VAAPI (Intel).
    if ffmpeg -hide_banner -loglevel error -y \
        -hwaccel vaapi -hwaccel_output_format vaapi -i "$src" \
        -vf "scale_vaapi=w=${tw}:h=${th},fps='min(24,source_fps)'" \
        -c:v h264_vaapi -b:v 4M -maxrate 6M -an -movflags +faststart "$out"; then
        :
    else
        echo "vaapi failed, falling back to software" >&2
        if ! ffmpeg -hide_banner -loglevel error -y -i "$src" \
            -vf "scale=${tw}:${th},fps='min(24,source_fps)'" \
            -c:v libx264 -preset veryfast -crf 23 -an \
            -movflags +faststart "$out"; then
            echo "optimization failed, using source" >&2
            rm -f "$out"
            echo "$src"
            return 0
        fi
    fi

    # Чистим старые копии, которые давно не использовались
    find "$CACHE_DIR" -maxdepth 1 -name '*.mp4' -mtime +30 -delete 2>/dev/null || true
    echo "$out"
}

start_mpvpaper() {
    local video="$1"
    local mon
    for mon in $(hyprctl monitors -j | python3 -c 'import json,sys; print("\n".join(m["name"] for m in json.load(sys.stdin)))'); do
        echo "starting mpvpaper on $mon: $video"
        setsid -f mpvpaper -f -p -o "no-audio loop hwdec=auto panscan=1.0" "$mon" "$video"
    done
}

case "$WALL" in
    *.mp4|*.MP4|*.webm|*.WEBM|*.mkv|*.MKV|*.mov|*.MOV|*.avi|*.AVI)
        stop_mpvpaper
        set_shell_wallpaper_enabled 0
        PLAY="$(optimized_video "$WALL")"
        sleep 0.5
        start_mpvpaper "$PLAY"
        ;;
    *)
        stop_mpvpaper
        set_shell_wallpaper_enabled 1
        ;;
esac

echo "hook done"
