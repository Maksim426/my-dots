#!/bin/bash
# "Caffeine": keep the Caelestia idle inhibitor enabled so the session
# doesn't lock/sleep from inactivity. Waits for the shell IPC to come up.

for _ in $(seq 1 120); do
    if /usr/bin/timeout 2 /usr/bin/caelestia shell idleInhibitor enable >/dev/null 2>&1; then
        exit 0
    fi
    sleep 0.5
done
exit 1
