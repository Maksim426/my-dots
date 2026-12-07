ллл#!/bin/bash

TABLET="xenx-x1-640-stylus"
LAPTOP="eDP-1"
EXTERNAL="DP-2"

# Вызываем меню выбора. 
# Если у тебя не wofi, а rofi, замени "wofi" на "rofi" в следующей строке.
CHOICE=$(echo -e "Только ноутбук\nТолько BenQ (DP-2)\nОба экрана" | wofi --dmenu -p "Планшет на:")

case "$CHOICE" in
    "Только ноутбук")
        hyprctl eval "hl.device({ name = \"$TABLET\", output = \"$LAPTOP\" })"
        notify-send "Планшет" "Привязан к ноутбуку"
        ;;
    "Только BenQ (DP-2)")
        hyprctl eval "hl.device({ name = \"$TABLET\", output = \"$EXTERNAL\" })"
        notify-send "Планшет" "Привязан к BenQ"
        ;;
    "Оба экрана")
        hyprctl eval "hl.device({ name = \"$TABLET\", output = \"\" })"
        notify-send "Планшет" "Работает на обоих экранах"
        ;;
esac
