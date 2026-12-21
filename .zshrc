# История команд
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY

# Цветные подсказки автодополнения (серый цвет)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#555555'

# Подгрузка автодополнения и подсветки
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null

# Стильный монохромный промпт с Caelestia и Fastfetch
autoload -U colors && colors

# Внешний вид строки ввода (Prompt)
PROMPT=$'\n%F{#ffffff}╭─ %F{#888888}Caelestia %F{#ffffff}in %F{#aaaaaa}%~\n%F{#ffffff}╰─❯ %f '

# Чёрно-белая подсветка команд
typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[command]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[builtin]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[alias]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[function]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[default]='fg=white'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=white,underline'
ZSH_HIGHLIGHT_STYLES[reserved-word]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[precommand]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=white'
ZSH_HIGHLIGHT_STYLES[path]='fg=white'
ZSH_HIGHLIGHT_STYLES[path_prefix]='fg=white'
ZSH_HIGHLIGHT_STYLES[autodirectory]='fg=white'
ZSH_HIGHLIGHT_STYLES[arg0]='bold,fg=white'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=white'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=white'

# PATH и переменные окружения
export PATH="/usr/local/sbin:/usr/local/bin:/usr/bin:/usr/sbin:/sbin:$HOME/.local/bin"
export PROXY_URL="http://127.0.0.1:10809"
export PATH="$HOME/.local/bin:$PATH"

# Твои алиасы
alias scrcpy="$HOME/.local/bin/scrcpy-connect"
alias GraphDraw='~/.config/hypr/tablet-toggle.sh'

# Функция для быстрого общения с локальным ИИ (Ollama)
setopt no_nomatch
unalias ai 2>/dev/null

# Функция для быстрого общения с локальным ИИ (Ollama) с автовыгрузкой из памяти
setopt no_nomatch
unalias ai 2>/dev/null

# Алиасы для ИИ (русские и английские)

# Умный запуск сессии
if [ "$(tty)" = "/dev/tty1" ]; then
    /usr/local/bin/session-launcher.sh
fi



# Умная функция для ИИ с поддержкой файлов и картинок

# ИИ Алиасы и Функция
ai() {
    if ! pgrep -x "ollama" > /dev/null; then
#        ollama serve > /dev/null 2>&1 &
        sleep 2
    fi

    local lock_file="/tmp/ollama_auto_kill.pid"
    echo "$$" > "$lock_file"

    local prompt=""
    local image_path=""
    local text_content=""

    for arg in "$@"; do
        if [ -f "$arg" ]; then
            case "${arg:e:l}" in
                png|jpg|jpeg|webp)
                    image_path="$arg"
                    ;;
                pdf)
                    if command -v pdftotext >/dev/null 2>&1; then
                        text_content="$(pdftotext "$arg" -)"
                    else
                        text_content="$(cat "$arg" 2>/dev/null)"
                    fi
                    ;;
                *)
                    text_content="$(cat "$arg" 2>/dev/null)"
                    ;;
            esac
        else
            prompt="$prompt $arg"
        fi
    done

    if [ -n "$image_path" ]; then
        echo "[+] Работаем с изображением: $image_path"
        ollama run qwen2.5vl:7b "$prompt" "$image_path"
    elif [ -n "$text_content" ]; then
        echo "[+] Читаем файл..."
        echo -e "Контекст из файла:\n$text_content\n\nВопрос:$prompt" | ollama run qwen2.5vl:7b
    else
        if [ -z "$prompt" ]; then
            ollama run qwen2.5-coder:7b
        else
            ollama run qwen2.5-coder:7b "$prompt"
        fi
    fi

    (
        sleep 300
        if [ -f "$lock_file" ]; then
            if [ "$(cat "$lock_file" 2>/dev/null)" -eq "$$" ]; then
                pkill -f "ollama runner" 2>/dev/null || pkill -x "ollama" 2>/dev/null
                rm -f "$lock_file"
            fi
        fi
    ) &!
}

# Алиасы
alias AI='ai'
alias ии='ai'
alias ИИ='ai'
alias terminal='ai'
alias Terminal='ai'
alias терминал='ai'
alias Терминал='ai'
# Конец ИИ
# ===== OLLAMA AI WRAPPER =====
ai() {
    local text_prompt=""
    local img_path=""

    for arg in "$@"; do
        if [[ -f "$arg" ]] && file --mime-type "$arg" | grep -qE '^image/'; then
            img_path="$arg"
        else
            if [[ -n "$text_prompt" ]]; then
                text_prompt="$text_prompt $arg"
            else
                text_prompt="$arg"
            fi
        fi
    done

    if [[ -z "$text_prompt" ]]; then
        echo "[!] Ошибка: Введите текстовый запрос."
        return 1
    fi

    if [[ -n "$img_path" ]]; then
        echo "[+] Работаем с изображением: $img_path"
        ollama run qwen2.5-coder:7b "$text_prompt" "$img_path"
    else
        ollama run qwen2.5-coder:7b "$text_prompt"
    fi
}

alias AI='ai'
alias ии='ai'
alias ИИ='ai'
alias terminal='ai'
alias Terminal='ai'
alias терминал='ai'
alias Терминал='ai'
[ -f "$HOME/.gemini_key" ] && export GEMINI_API_KEY="$(cat "$HOME/.gemini_key")"

# Кибернетический DevOps-цех
# agent/агент — OpenCode без интерфейса (headless), см. `agent --help`
alias agent="$HOME/.local/bin/agent"
alias Agent="$HOME/.local/bin/agent"
alias агент="$HOME/.local/bin/agent"
alias Агент="$HOME/.local/bin/agent"
# старый локальный агент остался доступен как agent-local / oi
alias agent-local='oi'
alias кибер='oi'
alias oi="~/.venvs/interpreter/bin/python ~/agent.py"



alias restore='python3 ~/.config/opencode/rotate_key.py'




export COARENA_API_KEY="__REDACTED__"
export COARENA_BASE_URL="https://coarena.ai/api/v1"



# Полностью чёрно-белый терминал
if [[ -n "$KITTY_PID" ]] && [[ -e "/tmp/kitty-${KITTY_PID}.sock" ]]; then
  kitten @ --to "unix:/tmp/kitty-${KITTY_PID}.sock" set-colors -a "$HOME/.config/kitty/bw.conf" >/dev/null 2>&1
fi
#ollama serve &

export PATH="$HOME/bin:$PATH"

alias android="/home/maksim/.local/bin/scrcpy-connect --auto"
alias opencode-api="$HOME/.local/bin/opencode-api"
alias Opencode-Api="$HOME/.local/bin/opencode-api"
alias opencode-key="$HOME/.local/bin/opencode-api"
alias gemini='gemini --model gemini-4-hydrogen'
alias gemini='gemini --model gemini-4-hydrogen'
export GEMINI_MODEL="gemini-4-hydrogen"
alias gemini='gemini --model gemini-4-hydrogen'
alias Gemini='gemini --model gemini-4-hydrogen'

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
