[[ -f ~/.bashrc ]] && . ~/.bashrc
if [ -z "$DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
    # Экран не очищаем (картинка загрузки остаётся до Caelestia), вывод глушим
    exec start-hyprland >/dev/null 2>&1
fi


# Added by Toolbox App
export PATH="$PATH:/home/maksim/.local/share/JetBrains/Toolbox/scripts"

