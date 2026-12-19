#!/bin/bash
# Aktualisiert das SimpMusic-AppImage in ~/Applications von GitHub.
# Verglichen wird die SHA256-Prüfsumme, nicht die Versionsnummer.
set -euo pipefail

app="$HOME/Applications/SimpMusic-x86_64.AppImage"
starter="$HOME/.local/share/applications/com-maxrave-simpmusic-MainKt.desktop"
api="https://api.github.com/repos/maxrave-dev/SimpMusic/releases/latest"

fehler() { echo "SimpMusic: $*" >&2; exit 1; }

json=$(curl -fsSL --max-time 30 "$api") || fehler "GitHub nicht erreichbar."
info=$(python3 -I -c '
import json, sys
d = json.load(sys.stdin)
for a in d["assets"]:
    if a["name"] == "SimpMusic-x86_64.AppImage":
        print(d["tag_name"], (a.get("digest") or "-").removeprefix("sha256:"), a["browser_download_url"])
' <<<"$json") || fehler "Antwort von GitHub nicht lesbar."
[ -n "$info" ] || fehler "Im neuesten Release liegt (noch) kein AppImage."
read -r version soll url <<<"$info"
[[ $version =~ ^v?[0-9][0-9A-Za-z.+-]*$ ]] || fehler "Unerwartete Versionsnummer: $version"
[[ $soll =~ ^[0-9a-f]{64}$ ]] || fehler "GitHub liefert keine Prüfsumme, Update abgebrochen."

if [ -f "$app" ] && [ "$(sha256sum < "$app" | cut -d' ' -f1)" = "$soll" ]; then
    echo "SimpMusic ist aktuell ($version)."
    exit 0
fi

echo "SimpMusic: lade $version ..."
mkdir -p "${app%/*}"
neu="$app.neu"
trap 'rm -f "$neu"' EXIT
curl -fL --progress-bar -o "$neu" "$url" || fehler "Download fehlgeschlagen."
[ "$(sha256sum < "$neu" | cut -d' ' -f1)" = "$soll" ] || fehler "Prüfsumme falsch, alte Version bleibt."

chmod +x "$neu"
mv -f "$neu" "$app"   # geht auch, während SimpMusic läuft
[ ! -f "$starter" ] || sed -i "s|^Comment=SimpMusic v[^ ]*|Comment=SimpMusic v${version#v}|" "$starter"

echo "SimpMusic ist jetzt auf $version."
if pgrep -f "^$app" >/dev/null; then
    echo "SimpMusic läuft noch in der alten Version: bitte ganz beenden und neu starten."
fi
