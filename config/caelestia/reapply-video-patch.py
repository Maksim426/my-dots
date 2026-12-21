#!/usr/bin/env python3
"""Повторно применить поддержку видео-обоев в caelestia-cli.

Нужен после обновления пакета caelestia-cli (пакет перезапишет wallpaper.py).
Запуск: sudo python3 ~/.config/caelestia/reapply-video-patch.py
"""
import glob
import sys

candidates = glob.glob("/usr/lib/python3.*/site-packages/caelestia/utils/wallpaper.py")
if not candidates:
    print("wallpaper.py не найден")
    sys.exit(1)

p = candidates[0]
s = open(p).read()

if "VIDEO_EXTS" in s:
    print("уже пропатчено:", p)
    sys.exit(0)

patches = []

old = '''def is_valid_image(path: Path) -> bool:
    return path.is_file() and path.suffix.lower() in [".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff", ".gif"]
'''
new = '''IMAGE_EXTS = [".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff", ".gif"]
VIDEO_EXTS = [".mp4", ".webm", ".mkv", ".mov", ".avi"]


def is_valid_image(path: Path) -> bool:
    return path.is_file() and path.suffix.lower() in IMAGE_EXTS + VIDEO_EXTS
'''
patches.append((old, new))

old = '''def check_wall(wall: Path, filter_size: tuple[int, int], threshold: float) -> bool:
    with Image.open(wall) as img:
        width, height = img.size
        return width >= filter_size[0] * threshold and height >= filter_size[1] * threshold
'''
new = '''def check_wall(wall: Path, filter_size: tuple[int, int], threshold: float) -> bool:
    if wall.suffix.lower() in VIDEO_EXTS:
        return True
    with Image.open(wall) as img:
        width, height = img.size
        return width >= filter_size[0] * threshold and height >= filter_size[1] * threshold
'''
patches.append((old, new))

old = '''def get_thumb(wall: Path, cache: Path) -> Path:
    thumb = cache / "thumbnail.jpg"

    if not thumb.exists():
        with Image.open(wall) as img:
            img = img.convert("RGB")
            img.thumbnail((128, 128), Image.Resampling.NEAREST)
            thumb.parent.mkdir(parents=True, exist_ok=True)
            img.save(thumb, "JPEG")
'''
new = '''def get_thumb(wall: Path, cache: Path) -> Path:
    thumb = cache / "thumbnail.jpg"

    if not thumb.exists():
        thumb.parent.mkdir(parents=True, exist_ok=True)
        if wall.suffix.lower() in VIDEO_EXTS:
            subprocess.run(
                ["ffmpeg", "-loglevel", "error", "-i", str(wall), "-frames:v", "1", "-q:v", "2", str(thumb)],
                check=True,
            )
        else:
            with Image.open(wall) as img:
                img = img.convert("RGB")
                img.thumbnail((128, 128), Image.Resampling.NEAREST)
                img.save(thumb, "JPEG")
'''
patches.append((old, new))

for old, new in patches:
    if old not in s:
        print("не найдено место для патча, версия пакета изменилась:", p)
        sys.exit(1)
    s = s.replace(old, new)

open(p, "w").write(s)
print("пропатчено:", p)
