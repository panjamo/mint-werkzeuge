#!/usr/bin/env bash
# Holt KeePassXC nach vorne (oder startet es) und zentriert das Fenster
# auf 90 % des Bildschirms (über center-window.sh).

CENTER="$(dirname "$(readlink -f "$0")")/center-window.sh"

find_win() {
    wmctrl -lx | awk 'tolower($3) ~ /keepassxc/ {print $1; exit}'
}

win_id=$(find_win)

if [[ -n "$win_id" ]]; then
    wmctrl -i -R "$win_id"
else
    # Läuft KeePassXC schon (z.B. im Tray versteckt), holt ein erneuter Aufruf
    # das bestehende Fenster zurück; sonst wird es gestartet.
    setsid keepassxc >/dev/null 2>&1 &

    # Bis zu 10 s auf das Fenster warten
    for _ in $(seq 50); do
        sleep 0.2
        win_id=$(find_win)
        [[ -n "$win_id" ]] && break
    done
    [[ -z "$win_id" ]] && exit 1
    sleep 0.3                     # dem Fenster kurz Zeit zum Aufbauen geben
    wmctrl -i -R "$win_id"
fi

# Warten, bis KeePassXC wirklich das aktive Fenster ist, dann zentrieren
for _ in $(seq 20); do
    [[ $(( $(xdotool getactivewindow 2>/dev/null || echo 0) )) -eq $(( win_id )) ]] && break
    sleep 0.1
done
"$CENTER" 90
