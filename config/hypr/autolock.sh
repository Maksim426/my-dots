#!/bin/bash
# Lock the session right after autologin into the Caelestia session.
# Autologin stays enabled; this only puts the Caelestia lock screen in front
# once the shell IPC is actually ready (the QML shell starts asynchronously).

log=/tmp/autolock.log
echo "$(date '+%F %T') autolock start" >> "$log"

for i in $(seq 1 120); do
    state=$(/usr/bin/timeout 2 /usr/bin/caelestia shell lock isLocked 2>/dev/null)

    if [ "$state" = "true" ]; then
        echo "$(date '+%F %T') already locked (attempt $i)" >> "$log"
        exit 0
    fi

    if [ "$state" = "false" ]; then
        /usr/bin/timeout 2 /usr/bin/caelestia shell lock lock >/dev/null 2>&1
        state=$(/usr/bin/timeout 2 /usr/bin/caelestia shell lock isLocked 2>/dev/null)
        if [ "$state" = "true" ]; then
            echo "$(date '+%F %T') locked (attempt $i)" >> "$log"
            exit 0
        fi
    fi

    sleep 0.5
done

echo "$(date '+%F %T') gave up waiting for shell" >> "$log"
