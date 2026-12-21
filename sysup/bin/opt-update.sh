#!/bin/bash
# Aktualisiert die Programme in /opt, die kein apt-Paket haben: calibre und RustDesk.
# Braucht sudo, läuft deshalb nur über den Alias sysup, nicht im täglichen Timer.
# Es wird nur geladen, wenn es wirklich eine neue Version gibt.
set -uo pipefail

gh_latest() {  # $1 = Repo, $2 = Teil des Dateinamens → "tag digest url"
    curl -fsSL --max-time 30 "https://api.github.com/repos/$1/releases/latest" | python3 -I -c '
import json, sys
d = json.load(sys.stdin)
for a in d["assets"]:
    if a["name"].endswith(sys.argv[1]):
        print(d["tag_name"], (a.get("digest") or "-").removeprefix("sha256:"), a["browser_download_url"]); break
' "$2"
}

# --- calibre ---------------------------------------------------------------
calibre_update() {
    local ist neu
    ist=$(/opt/calibre/calibre --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1)
    # erst ganz laden, dann suchen (grep -m1 direkt an curl gibt "curl: (23)")
    neu=$(curl -fsSL --max-time 30 https://api.github.com/repos/kovidgoyal/calibre/releases/latest) || neu=""
    neu=$(grep -m1 '"tag_name"' <<<"$neu" | grep -oE '[0-9]+(\.[0-9]+)+')
    [ -n "$neu" ] || { echo "calibre: GitHub nicht erreichbar." >&2; return 1; }
    # calibre zeigt 9.20 statt 9.20.0 an
    if [ "${ist%.0}" = "${neu%.0}" ]; then echo "calibre ist aktuell ($ist)."; return 0; fi
    echo "calibre: $ist → $neu (offizielles Installationsskript) ..."
    curl -fsSL https://download.calibre-ebook.com/linux-installer.sh | sudo sh /dev/stdin \
        && echo "calibre ist jetzt auf $neu." || { echo "calibre: Update fehlgeschlagen." >&2; return 1; }
}

# --- RustDesk --------------------------------------------------------------
rustdesk_update() {
    local app=/opt/rustdesk/RustDesk-x86_64.AppImage info version soll url ist tmp
    info=$(gh_latest rustdesk/rustdesk -x86_64.AppImage) || { echo "RustDesk: GitHub nicht erreichbar." >&2; return 1; }
    read -r version soll url <<<"$info"
    [[ $soll =~ ^[0-9a-f]{64}$ ]] || { echo "RustDesk: keine Prüfsumme, Update abgebrochen." >&2; return 1; }
    if [ -f "$app" ] && [ "$(sha256sum < "$app" | cut -d' ' -f1)" = "$soll" ]; then
        echo "RustDesk ist aktuell ($version)."; return 0
    fi
    echo "RustDesk: lade $version ..."
    tmp=$(mktemp)
    if curl -fL --progress-bar -o "$tmp" "$url" && [ "$(sha256sum < "$tmp" | cut -d' ' -f1)" = "$soll" ]; then
        sudo install -m755 -o root -g root "$tmp" "$app.neu" && sudo mv -f "$app.neu" "$app" \
            && echo "RustDesk ist jetzt auf $version."
    else
        echo "RustDesk: Download oder Prüfsumme fehlgeschlagen, alte Version bleibt." >&2
    fi
    rm -f "$tmp"
}

calibre_update
rustdesk_update
