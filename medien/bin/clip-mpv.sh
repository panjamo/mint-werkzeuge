#!/bin/bash
# Spielt eine Medien-URL aus dem Clipboard sofort in mpv ab: direkte Links
# (mp4, mp3, m3u8 ...) sowie Videoseiten von YouTube, ARD, ZDF, 3sat und Arte.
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

# Videoseiten, die mpv über yt-dlp abspielt. Nur einzelne Filme/Folgen,
# keine Übersichts-, Serien- oder Kanalseiten.
SEITEN=(
    # YouTube
    "^https?://((www|m|music)\.)?youtube\.com/(watch\?([^[:space:]#]*&)?v=|shorts/|live/)[a-z0-9_-]{11}([^a-z0-9_-][^[:space:]]*)?$"
    "^https?://youtu\.be/[a-z0-9_-]{11}([/?#][^[:space:]]*)?$"
    # ARD (mit BR, WDR, NDR, SWR, MDR, HR, RBB, SR)
    "^https?://((www|beta)\.)?ardmediathek\.de/([^/?#[:space:]]+/)?(video|live|player)/[^?#[:space:]]+([?#][^[:space:]]*)?$"
    # ZDF
    "^https?://(www\.)?zdf\.de/(video|play)/[^/?#[:space:]]+/[^?#[:space:]]+([?#][^[:space:]]*)?$"
    # 3sat
    "^https?://(www\.)?3sat\.de/([^/?#[:space:]]+/){2,}[^/?#[:space:]]+\.html([?#][^[:space:]]*)?$"
    # Arte
    "^https?://(www\.)?arte\.tv/[a-z]{2}/videos/[0-9]{6}-[0-9]{3}-[af]([/?#][^[:space:]]*)?$"
)

treffer=
for muster in "$re" "${SEITEN[@]}"; do
    [[ $url =~ $muster ]] && { treffer=1; break; }
done
[[ $treffer ]] || exit 0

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
# no-playlist: bei YouTube-Links mit &list=... nur das eine Video
mpv --force-window=immediate --ytdl-raw-options-append=no-playlist= -- "$url" >/dev/null 2>&1
if [ $? -eq 2 ]; then
    notify-send -i mpv "mpv" "Konnte die URL aus dem Clipboard nicht abspielen."
fi
