#!/bin/bash
PAM_DIR="/etc/xdg/quickshell/caelestia/assets/pam.d"
sudo cp "$PAM_DIR/passwd.original" "$PAM_DIR/passwd"
echo "2FA выключен. Обычный режим восстановлен."
