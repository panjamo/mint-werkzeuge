#!/bin/bash
# Spielt eine Medien-URL aus dem Clipboard sofort in mpv ab.
# Wird von CopyQ aufgerufen (automatischer Befehl "Medien-URL in mpv"),
# der Clipboard-Text kommt über stdin. Kein eigener Hintergrundprozess.

VIDEO='mp4|m4v|mkv|webm|mov|avi|mpg|mpeg|flv|ogv|wmv|3gp'
AUDIO='mp3|m4a|aac|ogg|oga|opus|flac|wav'
PLAYLIST='m3u8|m3u|mpd|pls|xspf|asx'

url=$(head -c 8192 | tr -d '\0')
# Leerraum am Anfang und Ende entfernen
url="${url#"${url%%[![:space:]]*}"}"
url="${url%"${url##*[![:space:]]}"}"

# Genau eine URL; Endung am Ende des Pfads, danach höchstens ?... oder #...
shopt -s nocasematch
re="^https?://[^/[:space:]]+/[^?#[:space:]]*\.($VIDEO|$AUDIO|$PLAYLIST)([?#][^[:space:]]*)?$"
[[ $url =~ $re ]] || exit 0

# Ein Kopiervorgang kann mehrere Clipboard-Ereignisse auslösen:
# dieselbe URL innerhalb von 2 Sekunden nur einmal starten.
stamp="${XDG_RUNTIME_DIR:-$HOME/.cache}/clip-mpv.last"
exec 9>>"$stamp"
flock 9
now=$(date +%s%3N)
{ read -r last; IFS= read -r last_url; } < "$stamp"
if [[ $last =~ ^[0-9]+$ && "$last_url" == "$url" ]] && (( now - last < 2000 )); then
    exit 0
fi
printf '%s\n%s\n' "$now" "$url" > "$stamp"
exec 9>&-

# Fenster sofort zeigen (auch bei MP3, damit man es schließen kann)
mpv --force-window=immediate -- "$url" >/dev/null 2>&1
if [ $? -eq 2 ]; then
    notify-send -i mpv "mpv" "Konnte die URL aus dem Clipboard nicht abspielen."
fi
