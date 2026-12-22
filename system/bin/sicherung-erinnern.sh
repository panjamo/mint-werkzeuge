#!/bin/bash
# Erinnert an die Déjà-Dup-Sicherung, wenn die letzte mehr als 7 Tage her ist.
# Läuft täglich über sicherung-erinnern.timer; Déjà Dup selbst sichert NICHT automatisch.
TAGE=7

letzte=$(gsettings get org.gnome.DejaDup last-backup | tr -d "'")
if [ -n "$letzte" ]; then
    alter=$(( ( $(date +%s) - $(date -d "$letzte" +%s) ) / 86400 ))
    [ "$alter" -lt "$TAGE" ] && exit 0
    text="Die letzte Sicherung ist $alter Tage her."
else
    text="Es gibt noch keine Sicherung."
fi

# Wartet höchstens eine Stunde auf einen Klick, dann gilt die Meldung als ignoriert.
antwort=$(timeout 1h notify-send -i deja-dup -w -A sichern="Jetzt sichern" \
    "Sicherung fällig" "$text Home-Ordner aufs NAS sichern?")
[ "$antwort" = "sichern" ] && setsid deja-dup --backup >/dev/null 2>&1 &
exit 0
