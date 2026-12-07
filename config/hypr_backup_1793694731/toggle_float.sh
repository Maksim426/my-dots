#!/bin/bash

# Проверяем, плавает ли уже активное окно
IS_FLOATING=$(hyprctl activewindow -j | grep '"floating":' | awk '{print $2}' | tr -d ',')

if [ "$IS_FLOATING" = "true" ]; then
    # Если уже плавает — возвращаем в тайлинг (сетку)
    hyprctl dispatch 'hl.dsp.toggle_floating()'
else
    # Если в сетке — переводим в плавающий режим, центрируем и задаем размер 70% экрана
    hyprctl dispatch 'hl.dsp.toggle_floating()'
    hyprctl dispatch 'hl.dsp.resize_window_pixel({ res = "70% 70%" })'
    hyprctl dispatch 'hl.dsp.center_window()'
fi
