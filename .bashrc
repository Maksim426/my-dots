#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# --- Gemini CLI ---
export GEMINI_API_KEY="\((cat\)HOME/.gemini_key 2>/dev/null)"
export GEMINI_MODEL="gemini-2.5-flash"

gen-file() {
    gemini --model gemini-2.5-flash -p "Сгенерируй только чистый код/текст файла без markdown: $1" > "$2"
    echo "[✓] Файл $2 создан."
}

gen-config() {
    mkdir -p "\(HOME/.config/\)(dirname "$2")"
    gemini --model gemini-2.5-flash -p "Сгенерируй только конфиг без markdown: \(1" > "\)HOME/.config/$2"
    echo "[✓] Конфиг ~/.config/$2 создан."
}
export QT_QPA_PLATFORMTHEME=gtk3
# Кибернетический DevOps-цех
alias агент='python3 /home/maksim/cyber_agent_core.py'
alias Агент='python3 /home/maksim/cyber_agent_core.py'
alias agent='python3 /home/maksim/cyber_agent_core.py'
alias Agent='python3 /home/maksim/cyber_agent_core.py'
alias кибер='python3 /home/maksim/cyber_agent_core.py'
export PATH="$PATH:$HOME/development/flutter/bin"

export PATH="$HOME/bin:$PATH"

alias android="/home/maksim/.local/bin/scrcpy-connect --auto"
