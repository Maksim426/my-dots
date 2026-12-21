#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# --- Gemini CLI ---
[ -f "$HOME/.gemini_key" ] && export GEMINI_API_KEY="$(cat "$HOME/.gemini_key")"
export GEMINI_MODEL="gemini-4-hydrogen"

gen-file() {
    gemini --model gemini-4-hydrogen -p "Сгенерируй только чистый код/текст файла без markdown: $1" > "$2"
    echo "[✓] Файл $2 создан."
}

gen-config() {
    mkdir -p "\(HOME/.config/\)(dirname "$2")"
    gemini --model gemini-2.5-flash -p "Сгенерируй только конфиг без markdown: \(1" > "\)HOME/.config/$2"
    echo "[✓] Конфиг ~/.config/$2 создан."
}
export QT_QPA_PLATFORMTHEME=gtk3
# Кибернетический DevOps-цех
# ~/.local/bin — чтобы agent/агент работали и как команды, и как алиасы
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# agent/агент — OpenCode без интерфейса (headless), см. `agent --help`
alias agent="$HOME/.local/bin/agent"
alias Agent="$HOME/.local/bin/agent"
alias AGENT="$HOME/.local/bin/agent"
alias агент="$HOME/.local/bin/agent"
alias Агент="$HOME/.local/bin/agent"
alias АГЕНТ="$HOME/.local/bin/agent"
# agent-models — выбрать модель по умолчанию
alias agent-models="$HOME/.local/bin/agent-models"
alias Agent-models="$HOME/.local/bin/agent-models"
# старый локальный агент на Ollama остался доступен как agent-local
alias agent-local='python3 /home/maksim/cyber_agent_core.py'
alias кибер='python3 /home/maksim/cyber_agent_core.py'
export PATH="$PATH:$HOME/development/flutter/bin"

export PATH="$HOME/bin:$PATH"

alias android="/home/maksim/.local/bin/scrcpy-connect --auto"

# --- Печать: tprint (CUPS: Canon G3430, по сети и USB) ---
alias tprint='/home/maksim/bin/tprint'

# --- OpenCode: случайный API-ключ ---
alias opencode-api="$HOME/.local/bin/opencode-api"
alias Opencode-Api="$HOME/.local/bin/opencode-api"
alias opencode-key="$HOME/.local/bin/opencode-api"

# --- Android SDK (без Android Studio) ---
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
alias emu='edge-gallery-launch.sh'
alias emu-stop='edge-gallery-launch.sh --stop'
# Зеркало Google для sdkmanager (dl.google.com из РФ отдаёт 404):
# export SDK_TEST_BASE_URL="https://mirrors.cloud.tencent.com/AndroidSDK/"

# Режим окон: по умолчанию сетка (tile), float переключает все окна в плавающие
alias float='wm-mode float'
alias tile='wm-mode tile'
alias wm-toggle='wm-mode toggle'

# --- Gemma 4 12B: стандартный интерфейс ollama ---
gemma() { ollama run gemma4:12b "$@"; }
alias Gemma='gemma'
alias terminal='gemma'
alias Terminal='gemma'
alias терминал='gemma'
alias Терминал='gemma'
alias н='gemma'
alias Н='gemma'
alias n='gemma'
alias N='gemma'
alias ии='gemma'
alias ИИ='gemma'
alias ai='gemma'
alias AI='gemma'
export DOTNET_ROOT="$HOME/.dotnet"
export PATH="$PATH:$HOME/.dotnet"
