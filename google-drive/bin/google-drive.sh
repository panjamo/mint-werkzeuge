#!/usr/bin/env bash
# Google Drives als Ordner einbinden oder aushängen .
# Aufruf: google-drive.sh ein|aus [KONTO ...]   (ohne Konto: alle)
# Die Konten stehen in ~/.config/google-drive.conf.
# Kein Umschalten: "ein" lässt Eingebundenes in Ruhe, "aus" Ausgehängtes.
# Kein Autostart: rclone läuft nur, solange ein Drive eingebunden ist.

CACHE="${GD_CACHE:-$HOME/.cache/rclone}"
ICON=/usr/share/icons/Papirus/48x48/places/folder-google-drive.svg

CONF="$HOME/.config/google-drive.conf"

zeilen() {   # Konten aus CONF, ohne Kommentare und Leerraum: kurz|Name|Remote|Ordner|Adresse
    sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/[[:space:]]*\|[[:space:]]*/|/g; /^#/d; /\|/!d' "$CONF" 2>/dev/null
}
konto() {   # setzt REMOTE, DIR, NAME
    local kurz rest
    while IFS='|' read -r kurz NAME REMOTE DIR rest; do
        if [[ $kurz == "$1" ]]; then
            REMOTE="${REMOTE%:}:"; DIR="${DIR/#\~/$HOME}"; return
        fi
    done < <(zeilen)
    echo "Unbekanntes Konto: $1 (siehe $CONF)" >&2; exit 2
}
eingebunden() { grep -qF " $DIR fuse.rclone " /proc/mounts; }
offen()       { grep -rqsE '"Dirty": *true' "$CACHE/vfsMeta/${REMOTE%:}"; }

aushaengen() {   # bis zu 15 Sekunden lang versuchen
    local ende=$((SECONDS + 15))
    until fusermount3 -u "$DIR" 2>/dev/null; do
        eingebunden || return 0
        (( SECONDS < ende )) || return 1
        sleep 1
    done
}
blockierer() {   # Programme, die $DIR benutzen, z. B. "doublecmd (123), bash (456)"
    local pid name liste=""
    for pid in $(timeout 10 fuser -m "$DIR" 2>/dev/null); do
        name=$(ps -o comm= -p "$pid") && liste+="${liste:+, }$name ($pid)"
    done
    # KeePassXC u. a. verbergen ihre offenen Dateien, fuser sieht sie nicht
    echo "${liste:-Programm nicht erkennbar}"
}

AKTION="$1"; shift
[[ "$AKTION" == ein || "$AKTION" == aus ]] || { echo "Aufruf: $0 ein|aus [KONTO ...]" >&2; exit 2; }
KONTEN=("$@"); [[ ${#KONTEN[@]} -eq 0 ]] && mapfile -t KONTEN < <(zeilen | cut -d"|" -f1)
if [[ ${#KONTEN[@]} -eq 0 ]]; then
    notify-send -i dialog-information "Google Drive" "Noch kein Konto eingetragen: $CONF"; exit 1
fi

# Doppelklick abfangen: nur ein Aufruf gleichzeitig
# (rclone erbt den Deskriptor nicht, sonst bliebe die Sperre bestehen)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/google-drive.lock"
flock -n 9 || exit 0

MELDUNG=(); FEHLER=0; ORDNER=()

for k in "${KONTEN[@]}"; do
    konto "$k"
    if [[ $AKTION == ein ]]; then
        if eingebunden; then
            MELDUNG+=("$NAME: war schon eingebunden"); ORDNER+=("$DIR"); continue
        fi
        if [[ -n "$(ls -A "$DIR" 2>/dev/null)" ]]; then
            MELDUNG+=("$NAME: Ordner ist nicht leer, abgebrochen"); FEHLER=1; continue
        fi
        mkdir -p "$DIR"
        rclone mount "$REMOTE" "$DIR" --vfs-cache-mode writes --cache-dir "$CACHE" \
            --daemon --daemon-wait 30s 9>&- </dev/null >/dev/null 2>&1
        if eingebunden; then
            MELDUNG+=("$NAME: eingebunden"); ORDNER+=("$DIR")
        else
            MELDUNG+=("$NAME: fehlgeschlagen (Internetverbindung?)"); FEHLER=1
        fi
    else
        if ! eingebunden; then
            MELDUNG+=("$NAME: war schon ausgehängt"); continue
        fi
        # Erst laufende Uploads abwarten (höchstens 2 Minuten)
        if offen; then
            notify-send -i "$ICON" "Google Drive" "$NAME: warte noch auf Uploads …"
            for _ in $(seq 120); do offen || break; sleep 1; done
        fi
        if offen; then
            MELDUNG+=("$NAME: Uploads noch nicht fertig, später noch einmal versuchen"); FEHLER=1
        elif aushaengen; then
            MELDUNG+=("$NAME: ausgehängt")
        else
            MELDUNG+=("$NAME: wird noch benutzt: $(blockierer)"); FEHLER=1
        fi
    fi
done

TEXT=$(printf '%s\n' "${MELDUNG[@]}")
if (( FEHLER )); then
    notify-send -u critical -i dialog-error "Google Drive" "$TEXT"
else
    notify-send -i "$ICON" "Google Drive" "$TEXT"
fi

exec 9>&-    # Sperre freigeben, sonst hält Double Commander sie fest
if [[ $AKTION == ein && ${#ORDNER[@]} -gt 0 && -z "$GD_NO_DC" ]]; then
    if [[ ${#ORDNER[@]} -ge 2 ]]; then
        setsid doublecmd --client -T -L "${ORDNER[0]}" -R "${ORDNER[1]}" >/dev/null 2>&1 &
    else
        setsid doublecmd --client -T "${ORDNER[0]}" >/dev/null 2>&1 &
    fi
fi
exit $FEHLER
