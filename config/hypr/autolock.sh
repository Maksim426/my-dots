#!/bin/bash
sleep 2

# Делаем серию попыток в течение 5 секунд, чтобы 100% залочить экран при любой скорости старта
for i in {1..8}; do
    hyprctl dispatch 'hl.dsp.global("caelestia:lock")' >> /tmp/autolock.log 2>&1
    sleep 0.6
done
