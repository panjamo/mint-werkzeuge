#!/usr/bin/env bash
# Zentriert das aktive Fenster auf dem Monitor, auf dem es sich befindet,
# und skaliert es auf 90 % der Monitorbreite und -höhe.
# Nutzung: center-window.sh [Prozent]   (Standard: 90)

PERCENT="${1:-90}"

WIN=$(xdotool getactivewindow 2>/dev/null) || exit 1

# Maximierung/Vollbild aufheben, sonst ignoriert der WM die neue Größe
wmctrl -i -r "$WIN" -b remove,maximized_vert,maximized_horz
wmctrl -i -r "$WIN" -b remove,fullscreen

# Aktuelle Fensterposition (für die Monitor-Erkennung)
eval "$(xdotool getwindowgeometry --shell "$WIN")"   # setzt X, Y, WIDTH, HEIGHT
CX=$(( X + WIDTH / 2 ))
CY=$(( Y + HEIGHT / 2 ))

# Monitor finden, der die Fenstermitte enthält (Fallback: erster Monitor)
read -r MX MY MW MH < <(
    xrandr --listactivemonitors | awk -v cx="$CX" -v cy="$CY" '
        NR > 1 {
            split($3, a, /[\/x+]/)   # W/mmW x H/mmH + X + Y
            w = a[1]; h = a[3]; x = a[5]; y = a[6]
            if (first == "") first = x " " y " " w " " h
            if (cx >= x && cx < x + w && cy >= y && cy < y + h) { print x, y, w, h; found = 1; exit }
        }
        END { if (!found) print first }'
)

# Zielgröße inkl. Fensterrahmen
TW=$(( MW * PERCENT / 100 ))
TH=$(( MH * PERCENT / 100 ))
TX=$(( MX + (MW - TW) / 2 ))
TY=$(( MY + (MH - TH) / 2 ))

# Rahmen (Titelleiste etc.) abziehen, damit das Fenster samt Rahmen exakt passt
read -r FL FR FT FB < <(
    xprop -id "$WIN" _NET_FRAME_EXTENTS 2>/dev/null \
        | awk -F' = ' '/=/{gsub(/,/, "", $2); print $2; exit}'
)
FL=${FL:-0}; FR=${FR:-0}; FT=${FT:-0}; FB=${FB:-0}

# Client-Side-Decorations (GTK, Zed, ...): unsichtbaren Schattenrand dazurechnen,
# damit der *sichtbare* Teil genau die Zielgröße hat
read -r GL GR GT GB < <(
    xprop -id "$WIN" _GTK_FRAME_EXTENTS 2>/dev/null \
        | awk -F' = ' '/=/{gsub(/,/, "", $2); print $2; exit}'
)
GL=${GL:-0}; GR=${GR:-0}; GT=${GT:-0}; GB=${GB:-0}
TX=$(( TX - GL )); TY=$(( TY - GT ))

CW=$(( TW - FL - FR + GL + GR ))
CH=$(( TH - FT - FB + GT + GB ))

# Cinnamon/Muffin interpretiert die Position als Ecke des Fensterinhalts,
# daher Rahmen (Titelleiste) zur Position addieren
wmctrl -i -r "$WIN" -e "0,$(( TX + FL )),$(( TY + FT )),$CW,$CH"
