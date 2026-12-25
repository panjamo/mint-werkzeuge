#!/usr/bin/env bash
# Beim Einloggen die Google Drives für Nemo (GVFS) einbinden.
# Die Adressen stehen in der letzten Spalte von ~/.config/google-drive.conf.
mapfile -t URIS < <(sed -E '/^[[:space:]]*#/d' "$HOME/.config/google-drive.conf" 2>/dev/null |
  awk -F'|' '{gsub(/[[:space:]]/, "", $5)} $5 {print "google-drive://" $5 "/"}')
[ ${#URIS[@]} -gt 0 ] || exit 0
TIMEOUT=120
ELAPSED=0

alle_da() {
  for u in "${URIS[@]}"; do
    gio mount -l | grep -qF -- "-> $u" || return 1
  done
}

while [ "$ELAPSED" -lt "$TIMEOUT" ]; do
  # Prüfen, ob der Secret-Service-Dienst verfügbar ist
  if busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/login org.freedesktop.Secret.Collection Locked 2>/dev/null | grep -q "false"; then
    for u in "${URIS[@]}"; do
      gio mount "$u" >/dev/null 2>&1
    done
    alle_da && exit 0
  fi
  sleep 2
  ELAPSED=$((ELAPSED + 2))
done

# Fallback-Versuch nach Timeout
for u in "${URIS[@]}"; do
  gio mount "$u" >/dev/null 2>&1 || true
done
