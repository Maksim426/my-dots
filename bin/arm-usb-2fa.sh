#!/bin/bash
PAM_DIR="/etc/xdg/quickshell/caelestia/assets/pam.d"
sudo cp "$PAM_DIR/passwd.2fa" "$PAM_DIR/passwd"
echo "2FA включён. Следующая разблокировка потребует USB-ключ."
