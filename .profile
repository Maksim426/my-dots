

# Локальные команды (~/.local/bin: agent, агент и др.)
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Added by Toolbox App
export PATH="$PATH:/home/maksim/.local/share/JetBrains/Toolbox/scripts"

