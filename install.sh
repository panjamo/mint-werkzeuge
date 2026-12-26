#!/bin/bash
# Richtet dieses Repo auf dem Rechner ein. --pruefen zeigt nur, was fehlt. Siehe README.md.
set -uo pipefail
REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
. "$REPO/einrichten.sh"
NORMAL=(fenster medien sysup email system)
RECHNER=(google-drive rdp macbook)      # an bestimmte Konten oder Rechner gebunden, nur auf ausdrückliche Wahl
THEMEN_HILFE=" [THEMA ...]
  Themen: ${NORMAL[*]}
  nur ausdrücklich: ${RECHNER[*]}"
optionen "$@"

fenster() {
    pakete wmctrl xdotool x11-utils x11-xserver-utils gnome-terminal
    ordner "$REPO/fenster"
    verknuepfe "$REPO/fenster/config/x-fsearch-mimeapps.list" "$HOME/.config/x-fsearch-mimeapps.list"
    command -v fsearch >/dev/null && kuerzel FSearch "$BIN/fsearch-dc" '<Primary><Shift><Alt>e'
    kuerzel Brave "$BIN/brave-focus.sh" '<Shift><Super>g'
    kuerzel Gemini "$BIN/gemini-focus.sh" '<Super>g'
    kuerzel "Center Window" "$BIN/center-window.sh" '<Alt><Super>c'
    kuerzel KeePassXC "$BIN/keepassxc-focus.sh" '<Super>k'
    kuerzel "Claude Code" "$BIN/claude-terminal.sh" '<Primary><Super>g'
    kuerzel "Double Commander" "$BIN/doublecmd-focus.sh" '<Primary><Super>d'
    von_hand "Gemini in Brave als App installieren; weicht die App-ID ab, oben in gemini-focus.sh eintragen"
    von_hand "FSearch: in fsearch.conf unter [Applications] folder_open_cmd auf dc-zeigen.sh setzen (FSearch vorher schließen)"
}

medien() {
    local f t
    pakete mpv copyq libnotify-bin
    programm yt-dlp "https://github.com/yt-dlp/yt-dlp/releases"
    ordner "$REPO/medien"
    for f in "$REPO"/medien/config/mpv/*.conf "$REPO"/medien/config/mpv/scripts/*; do
        verknuepfe "$f" "$HOME/.config/mpv/${f#"$REPO"/medien/config/mpv/}"
    done
    # Cinnamon belegt die Medientasten selbst; für das eigene Skript müssen sie frei sein
    if [ -z "$PRUEFEN" ] && command -v gsettings >/dev/null; then
        for t in play pause next previous stop; do
            f=$(gsettings get $KB.media-keys $t 2>/dev/null) || break
            [[ $f == *XF86Audio* ]] || continue
            frage "  Medientaste „$t“ in Cinnamon freigeben (steuert dann den aktiven Player)?" &&
                gsettings set $KB.media-keys $t '[]'
        done
    fi
    kuerzel "Play/Pause (aktiver Player)" "$BIN/media-playpause.sh" XF86AudioPlay XF86AudioPause
    kuerzel "Weiter (aktiver Player)" "$BIN/media-playpause.sh next" XF86AudioNext
    kuerzel "Zurück (aktiver Player)" "$BIN/media-playpause.sh previous" XF86AudioPrev
    kuerzel "Stopp (aktiver Player)" "$BIN/media-playpause.sh stop" XF86AudioStop
    grep -qs clip-mpv.sh "$HOME/.config/copyq/copyq-commands.ini" ||
        offen "CopyQ-Befehl für clip-mpv.sh fehlt (in CopyQ F6, automatischer Befehl, siehe README)"
    von_hand "mpv.conf ist auf Intel HD 6000 und 1440x900 abgestimmt: hwdec und ytdl-format anpassen"
}

sysup() {
    pakete curl python3
    ordner "$REPO/sysup"
    timer sysup.timer "täglich eigene Programme aktualisieren"
    grep -qs 'alias sysup=' "$HOME/.bashrc" "$HOME/.bash_aliases" || offen "Alias sysup fehlt in ~/.bashrc (siehe README)"
}

email() {
    pakete thunderbird python3
    ordner "$REPO/email"
    lokal "$HOME/.config/email-oeffnen.conf" <<'E'
# Absender für email_oeffnen.py, wenn im Entwurf kein **Von:** steht.
# Die Adresse muss in Thunderbird eingerichtet sein. Ohne Eintrag gilt die Standard-Identität von Thunderbird.
#
# Beispiel:
# absender = vorname.nachname@example.org
E
}

system() {
    pakete python3-gi gir1.2-secret-1 cifs-utils libnotify-bin deja-dup
    ordner "$REPO/system"
    timer sicherung-erinnern.timer "erinnert an überfällige Déjà-Dup-Sicherungen"
    timer abbild-erinnern.timer "erinnert alle drei Monate an ein Abbild der Systemplatte"
    von_hand "NAS einbinden: sudo $BIN/nas-einbinden.sh"
}

google-drive() {
    pakete fuse3 gvfs-backends libnotify-bin
    programm rclone "https://rclone.org/downloads/"
    ordner "$REPO/google-drive"
    erzeuge "$REPO/google-drive/autostart/mount-gdrive.desktop" "$HOME/.config/autostart/mount-gdrive.desktop"
    lokal "$HOME/.config/google-drive.conf" <<'E'
# Google-Konten für google-drive.sh (Ordner per rclone) und mount-gdrive.sh (Nemo, beim Anmelden).
# Eine Zeile je Konto, beliebig viele, Spalten mit | getrennt:
#   Kurzname | Anzeigename | rclone-Remote | Ordner zum Einbinden | Google-Adresse
# Das Remote vorher mit „rclone config“ anlegen. Die Google-Adresse braucht nur Nemo: Konto dafür in den
# Online-Konten hinzufügen, sonst die letzte Spalte leer lassen.
#
# Beispiel:
# privat | Privat | gdrive | ~/GoogleDrive | vorname.nachname@gmail.com
E
    von_hand "Google Drive: je Konto „rclone config“ ausführen, für Nemo zusätzlich in den Online-Konten hinzufügen"
}

rdp() {
    pakete freerdp3-x11 wakeonlan xdotool python3-gi gir1.2-gtk-3.0 libnotify-bin
    programm keyring-secret "Thema system"
    ordner "$REPO/rdp"
    von_hand "Windows-Passwort in den Schlüsselbund; der Befehl wartet auf die Eingabe: keyring-secret store windows-rdp 'Windows RDP'"
    lokal "$HOME/.config/rdp-windows.conf" <<'E'
# Windows-Rechner für rdp-windows.sh. Werte in einfache Anführungszeichen, das Passwort gehört in den Schlüsselbund.
#
# Beispiel: Adresse, bei Bedarf mit Port, und Benutzer (Microsoft-Konto mit \ davor):
# RDP_HOST='192.168.1.20:3389'
# RDP_BENUTZER='\vorname@example.org'
#
# Nur nötig, wenn der Rechner über das Netz geweckt werden soll (Wake-on-LAN):
# WOL_MAC='00:11:22:33:44:55'
# WOL_BROADCAST='192.168.1.255'
E
}

macbook() {   # Teile für root: Kopien, keine Verknüpfungen
    local q z neu=''
    if [ ! -e /sys/class/leds/smc::kbd_backlight ]; then echo "  Kein MacBook-Tastaturlicht gefunden, übersprungen"; return; fi
    for q in usr/local/sbin/tastaturlicht-boot.sh etc/systemd/system/tastaturlicht-boot.service etc/systemd/system/power-profile-boot.service; do
        z="/$q"; cmp -s "$REPO/macbook/$q" "$z" && continue
        offen "Datei für root: $z"; neu=1
    done
    [ -z "$neu" ] || [ -n "$PRUEFEN" ] && return
    frage "  Mit sudo installieren und einschalten?" || return 0
    sudo install -m 755 "$REPO/macbook/usr/local/sbin/tastaturlicht-boot.sh" /usr/local/sbin/ &&
    sudo install -m 644 "$REPO"/macbook/etc/systemd/system/*.service /etc/systemd/system/ &&
    sudo systemctl daemon-reload &&
    sudo systemctl enable tastaturlicht-boot.service power-profile-boot.service
}

if [ ${#REST[@]} = 0 ]; then
    if [ -n "$PRUEFEN" ] || [ -n "$JA" ]; then REST=("${NORMAL[@]}")
    else for t in "${NORMAL[@]}"; do frage "Thema $t einrichten?" && REST+=("$t"); done; fi
fi
for t in "${REST[@]}"; do
    [[ " ${NORMAL[*]} ${RECHNER[*]} " == *" $t "* ]] || { echo "Unbekanntes Thema: $t" >&2; hilfe >&2; exit 2; }
done
for t in "${REST[@]}"; do echo "== $t"; "$t"; done
fertig
