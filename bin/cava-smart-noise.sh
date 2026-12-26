#!/usr/bin/env bash

# Создаем виртуальный аудиопоток для CAVA
pactl load-module module-null-sink sink_name=cava_noise sink_properties=device.description="CavaNoise" &>/dev/null

while true; do
    # Проверяем активные аудиопотоки (кроме нашей генерации)
    PLAYING=$(pactl list sink-inputs 2>/dev/null | grep -E "application.name|media.name" | grep -v "pw-play" | wc -l)

    if [ "$PLAYING" -eq 0 ]; then
        # Если тишина — подаем легкий фоновый сигнал для движения
        pw-play --volume=0.00001 /dev/urandom &>/dev/null &
        NOISE_PID=$!
        sleep 1.5
        kill $NOISE_PID &>/dev/null
    else
        # Если играет музыка — ждем и не мешаем
        sleep 2
    fi
done
