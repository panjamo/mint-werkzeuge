#!/usr/bin/env bash
# Google Drive ein/aus: bindet das rclone-Remote "gdrive" als Ordner ein und
# öffnet ihn im Double Commander; der nächste Aufruf hängt ihn wieder aus.
# Kein Autostart: rclone läuft nur, solange das Drive eingebunden ist.

REMOTE="${GD_REMOTE:-gdrive:}"           # die GD_*-Variablen sind nur für Tests
DIR="${GD_DIR:-$HOME/GoogleDrive}"
CACHE="${GD_CACHE:-$HOME/.cache/rclone}"

ok()     { notify-send -i $I "Google Drive" "$1"; }
fehler() { notify-send -u critical -i dialog-error "Google Drive" "$1"; exit 1; }
eingebunden() { grep -qF " $DIR fuse.rclone " /proc/mounts; }
offen()  { grep -rqsE '"Dirty": *true' "$CACHE/vfsMeta"; }

# Doppelklick abfangen: nur ein Aufruf gleichzeitig
# (rclone erbt den Deskriptor nicht, sonst bliebe die Sperre bestehen)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/google-drive.lock"
flock -n 9 || exit 0

if eingebunden; then
    # Erst laufende Uploads abwarten (höchstens 2 Minuten)
    if offen; then
        ok "Warte noch auf Uploads …"
        for _ in $(seq 120); do offen || break; sleep 1; done
        offen && fehler "Uploads sind noch nicht fertig. Bitte später noch einmal versuchen."
    fi
    fusermount3 -u "$DIR" 2>/dev/null \
        || fehler "Wird noch benutzt. Bitte den Ordner im Double Commander verlassen und offene Dateien schließen."
    ok "Ausgehängt"
else
    [[ -z "$(ls -A "$DIR" 2>/dev/null)" ]] || fehler "$DIR ist nicht leer, einbinden abgebrochen."
    mkdir -p "$DIR"
    rclone mount "$REMOTE" "$DIR" --vfs-cache-mode writes --cache-dir "$CACHE" \
        --daemon --daemon-wait 30s 9>&- >/dev/null 2>&1
    eingebunden || fehler "Einbinden fehlgeschlagen. Besteht eine Internetverbindung?"
    ok "Eingebunden"
    exec 9>&-    # Sperre freigeben, sonst hält Double Commander sie fest
    if [[ -z "$GD_NO_DC" ]]; then
        setsid doublecmd --client "$DIR" >/dev/null 2>&1 &
    fi
fi
