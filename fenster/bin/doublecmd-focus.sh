#!/usr/bin/env bash
# Holt den Double Commander nach vorne oder startet ihn, falls er nicht läuft.

# Hauptfenster bevorzugen (Titel beginnt mit "Double Commander")
win_id=$(wmctrl -lx | awk 'tolower($3) ~ /doublecmd/ {
    if (!first) first = $1
    if ($0 ~ / Double Commander/) { print $1; found = 1; exit }
} END { if (!found && first) print first }')

if [[ -n "$win_id" ]]; then
    wmctrl -i -R "$win_id"
else
    setsid doublecmd -P R >/dev/null 2>&1 &
fi
