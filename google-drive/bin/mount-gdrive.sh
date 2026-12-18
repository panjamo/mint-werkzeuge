#!/usr/bin/env bash
URI="google-drive://benutzer@example.org/"
TIMEOUT=120
ELAPSED=0

while [ "$ELAPSED" -lt "$TIMEOUT" ]; do
  # Prüfen, ob der Secret-Service-Dienst verfügbar ist
  if busctl --user get-property org.freedesktop.secrets /org/freedesktop/secrets/collection/login org.freedesktop.Secret.Collection Locked 2>/dev/null | grep -q "false"; then
    if gio mount "$URI" >/dev/null 2>&1; then
      exit 0
    fi
  fi
  sleep 2
  ELAPSED=$((ELAPSED + 2))
done

# Fallback-Versuch nach Timeout
gio mount "$URI" >/dev/null 2>&1 || true
