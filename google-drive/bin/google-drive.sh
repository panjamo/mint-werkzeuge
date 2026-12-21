#!/usr/bin/env bash
# Google Drives als Ordner einbinden oder aushängen (beide Konten).
# Aufruf: google-drive.sh ein|aus [eins] [zwei]   (ohne Konto: beide)
# Kein Umschalten: "ein" lässt Eingebundenes in Ruhe, "aus" Ausgehängtes.
# Kein Autostart: rclone läuft nur, solange ein Drive eingebunden ist.

CACHE="${GD_CACHE:-$HOME/.cache/rclone}"
ICON=/usr/share/icons/Papirus/48x48/places/folder-google-drive.svg

konto() {   # setzt REMOTE, DIR, NAME
    case "$1" in
        eins) REMOTE=gdrive:      DIR="$HOME/GoogleDrive-1"; NAME=Eins ;;
        zwei)  REMOTE=gdrive-2: DIR="$HOME/GoogleDrive-2";  NAME=Zwei ;;
        *) echo "Unbekanntes Konto: $1" >&2; exit 2 ;;
    esac
}
eingebunden() { grep -qF " $DIR fuse.rclone " /proc/mounts; }
offen()       { grep -rqsE '"Dirty": *true' "$CACHE/vfsMeta/${REMOTE%:}"; }

AKTION="$1"; shift
[[ "$AKTION" == ein || "$AKTION" == aus ]] || { echo "Aufruf: $0 ein|aus [eins] [zwei]" >&2; exit 2; }
KONTEN=("$@"); [[ ${#KONTEN[@]} -eq 0 ]] && KONTEN=(eins zwei)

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
        elif fusermount3 -u "$DIR" 2>/dev/null || { sleep 2; fusermount3 -u "$DIR" 2>/dev/null; }; then
            MELDUNG+=("$NAME: ausgehängt")
        else
            MELDUNG+=("$NAME: wird noch benutzt (Double Commander/Terminal im Ordner?)"); FEHLER=1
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
    if [[ ${#ORDNER[@]} -eq 2 ]]; then
        setsid doublecmd --client -T -L "${ORDNER[0]}" -R "${ORDNER[1]}" >/dev/null 2>&1 &
    else
        setsid doublecmd --client -T "${ORDNER[0]}" >/dev/null 2>&1 &
    fi
fi
exit $FEHLER
