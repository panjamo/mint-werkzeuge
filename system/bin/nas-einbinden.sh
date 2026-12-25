#!/bin/bash
# Bindet Freigaben der Synology fest unter /mnt/nas ein (fstab + Automount).
# Aufruf: sudo ~/.local/bin/nas-einbinden.sh   (erneut ausführbar)
set -euo pipefail
HOST=nas.fritz.box
BASE=/mnt/nas
CRED=/etc/samba/nas.cred
FSTAB=/etc/fstab
[ "$EUID" = 0 ] || { echo "Bitte mit sudo starten."; exit 1; }
OWNER_UID=${SUDO_UID:-1000}; OWNER_GID=${SUDO_GID:-1000}

ALT=$(sed -n 's/^username=//p' "$CRED" 2>/dev/null || true)   # Benutzer vom letzten Mal vorschlagen
read -rp "Synology-Benutzer${ALT:+ [$ALT]}: " U; U=${U:-$ALT}
[ -n "$U" ] || { echo "Kein Benutzer angegeben."; exit 1; }
read -rsp "Passwort: " P; echo
TMP=$(mktemp); trap 'rm -f "$TMP" "$TMP.fstab"' EXIT   # mktemp: nur root lesbar
printf 'username=%s\npassword=%s\n' "$U" "$P" > "$TMP"; unset P

if ! OUT=$(smbclient -g -A "$TMP" -L "//$HOST" 2>&1); then
  echo "Anmeldung fehlgeschlagen, nichts geändert:"; echo "$OUT"; exit 1
fi
mapfile -t S < <(awk -F'|' '$1=="Disk" && $2 !~ /\$$/ {print $2}' <<<"$OUT")
[ "${#S[@]}" -gt 0 ] || { echo "Keine Freigaben gefunden, nichts geändert."; exit 1; }

echo; echo "Freigaben:"; for i in "${!S[@]}"; do echo "  $((i+1))) ${S[i]}"; done
echo "  a) alle, jeweils als Unterordner von $BASE"
read -rp "Auswahl (Nummer = direkt unter $BASE): " C
SH=(); MP=()
if [ "$C" = a ]; then
  for s in "${S[@]}"; do
    if smbclient -A "$TMP" "//$HOST/$s" -c 'ls' >/dev/null 2>&1; then
      SH+=("$s"); MP+=("$BASE/$s")
    else echo "  übersprungen (kein Zugriff): $s"; fi
  done
  [ "${#SH[@]}" -gt 0 ] || { echo "Kein Zugriff auf irgendeine Freigabe."; exit 1; }
elif [[ "$C" =~ ^[1-9][0-9]?$ ]] && [ "$C" -le "${#S[@]}" ]; then
  SH=("${S[C-1]}"); MP=("$BASE")
else echo "Ungültige Auswahl, nichts geändert."; exit 1; fi

# alte Einbindungen eines früheren Laufs lösen
while read -r m; do
  [ -n "$m" ] || continue
  u=$(systemd-escape -p "$(printf '%b' "$m")")
  systemctl stop "$u.automount" "$u.mount" 2>/dev/null || true
done < <(sed -n '/^# BEGIN nas-einbinden/,/^# END nas-einbinden/p' "$FSTAB" | awk '$3=="cifs"{print $2}' | sed 's/\\040/\\x20/g')

install -m 600 -o root -g root "$TMP" "$CRED"
esc() { printf '%s' "${1// /\\040}"; }
{
  sed '/^# BEGIN nas-einbinden/,/^# END nas-einbinden/d' "$FSTAB"
  echo "# BEGIN nas-einbinden"
  for i in "${!SH[@]}"; do
    # vers=2.0: die NAS kann (Stand 12/2026) nichts Neueres
    # before=remote-fs: beim Abschalten erst Programme beenden, dann aushängen; echo_interval: totes NAS schneller erkennen
    echo "$(esc "//$HOST/${SH[i]}") $(esc "${MP[i]}") cifs credentials=$CRED,vers=2.0,uid=$OWNER_UID,gid=$OWNER_GID,file_mode=0644,dir_mode=0755,iocharset=utf8,_netdev,nofail,x-systemd.before=remote-fs.target,echo_interval=10,x-systemd.automount,x-systemd.idle-timeout=300,x-systemd.mount-timeout=15 0 0"
  done
  echo "# END nas-einbinden"
} > "$TMP.fstab"
BAK="$FSTAB.bak-nas-$(date +%Y%m%d-%H%M%S)"
cp -a "$FSTAB" "$BAK"
cat "$TMP.fstab" > "$FSTAB"
systemctl daemon-reload

echo; RC=0
for m in "${MP[@]}"; do
  mkdir -p "$m"
  systemctl start "$(systemd-escape -p --suffix=automount "$m")" || true
  if ls "$m/" >/dev/null 2>&1 && findmnt -t cifs "$m" >/dev/null; then echo "OK      $m"
  else echo "FEHLER  $m"; RC=1; fi
done
echo "Sicherung der alten fstab: $BAK"
[ $RC = 0 ] || echo "Details: sudo dmesg | grep -i cifs | tail"
exit $RC
