#!/usr/bin/env bash
# Zeigt einen Pfad im RECHTEN Panel des laufenden Double Commander.
#   dc-zeigen.sh PFAD          -> Ordner des Pfads öffnen, Eintrag markiert
#   dc-zeigen.sh --ordner PFAD -> ist PFAD ein Ordner, diesen selbst öffnen
# Benutzt von FSearch (folder_open_cmd und Doppelklick auf Ordner).
ordner_selbst=0
[[ $1 == --ordner ]] && { ordner_selbst=1; shift; }
pfad=$1
[[ $pfad == file://* ]] && pfad=$(python3 -c 'import sys,urllib.parse;print(urllib.parse.unquote(sys.argv[1][7:]))' "$pfad")
[[ -z $pfad ]] && exit 1
pfad=${pfad%/}; [[ -z $pfad ]] && pfad=/

if (( ordner_selbst )) && [[ -d $pfad ]]; then
    ziel=$pfad/          # Ordner betreten
else
    ziel=$pfad           # Ordner des Eintrags öffnen, Eintrag markieren
fi

setsid doublecmd --client -P R -R "$ziel" >/dev/null 2>&1 &
sleep 0.4
win_id=$(wmctrl -lx | awk 'tolower($3) ~ /doublecmd/ && / Double Commander/ {print $1; exit}')
[[ -n $win_id ]] && wmctrl -i -R "$win_id"
exit 0
