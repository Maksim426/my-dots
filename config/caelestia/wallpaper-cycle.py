#!/usr/bin/env python3
"""Cycle the current wallpaper to the next one in the Caelestia wallpaper list."""
import subprocess
import sys


def out(args):
    r = subprocess.run(args, capture_output=True, text=True)
    return r.stdout.strip()


paths = [p for p in out(["caelestia", "shell", "wallpaper", "list"]).splitlines() if p]
current = out(["caelestia", "shell", "wallpaper", "get"])

if not paths:
    sys.exit(0)

if current in paths:
    idx = paths.index(current)
    nxt = paths[(idx + 1) % len(paths)]
else:
    nxt = paths[0]

subprocess.run(["caelestia", "wallpaper", "-f", nxt])
