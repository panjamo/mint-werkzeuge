#!/bin/bash
# Aktualisiert signal-cli (native Linux-Version) in ~/.local/bin von GitHub.
# Wichtig für den Postboten: Ein zu altes signal-cli lehnt Signal irgendwann ab.
set -euo pipefail

bin="$HOME/.local/bin/signal-cli"
api="https://api.github.com/repos/AsamK/signal-cli/releases/latest"

fehler() { echo "signal-cli: $*" >&2; exit 1; }

json=$(curl -fsSL --max-time 30 "$api") || fehler "GitHub nicht erreichbar."
info=$(python3 -I -c '
import json, sys
d = json.load(sys.stdin)
for a in d["assets"]:
    if a["name"].endswith("-Linux-native.tar.gz"):
        print(d["tag_name"], (a.get("digest") or "-").removeprefix("sha256:"), a["browser_download_url"])
' <<<"$json") || fehler "Antwort von GitHub nicht lesbar."
[ -n "$info" ] || fehler "Im neuesten Release liegt (noch) keine Linux-Version."
read -r version soll url <<<"$info"
[[ $version =~ ^v?[0-9][0-9A-Za-z.+-]*$ ]] || fehler "Unerwartete Versionsnummer: $version"
[[ $soll =~ ^[0-9a-f]{64}$ ]] || fehler "GitHub liefert keine Prüfsumme, Update abgebrochen."

ist=$("$bin" --version 2>/dev/null | awk '{print $2}') || ist=""
if [ "$ist" = "${version#v}" ]; then
    echo "signal-cli ist aktuell ($version)."
    exit 0
fi

echo "signal-cli: lade $version (installiert: ${ist:-keins}) ..."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fL --progress-bar -o "$tmp/sc.tar.gz" "$url" || fehler "Download fehlgeschlagen."
[ "$(sha256sum < "$tmp/sc.tar.gz" | cut -d' ' -f1)" = "$soll" ] || fehler "Prüfsumme falsch, alte Version bleibt."
tar -xzf "$tmp/sc.tar.gz" -C "$tmp" --no-same-owner
neu=$(find "$tmp" -type f -name signal-cli -perm -u+x | head -1)
[ -n "$neu" ] || fehler "Im Archiv kein signal-cli gefunden."
"$neu" --version >/dev/null || fehler "Neue Version startet nicht, alte bleibt."

install -m755 "$neu" "$bin.neu"
mv -f "$bin.neu" "$bin"   # geht auch, während der Postbote es gerade nutzt
echo "signal-cli ist jetzt auf $version."
