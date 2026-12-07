[[ -f ~/.bashrc ]] && . ~/.bashrc
if [ -z "$DISPLAY" ] && [ "$XDG_VTNR" = 1 ]; then
    # Очищаем терминал и глушим весь вывод start-hyprland в /dev/null
    clear
    exec start-hyprland >/dev/null 2>&1
fi


# Added by Toolbox App
export PATH="$PATH:/home/maksim/.local/share/JetBrains/Toolbox/scripts"

