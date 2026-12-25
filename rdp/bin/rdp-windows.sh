#!/usr/bin/env bash
# Weckt einen Windows-Rechner und verbindet per RDP.
# Adresse, Benutzer und MAC stehen in ~/.config/rdp-windows.conf, das Passwort im Schlüsselbund ("windows-rdp").

LOG="$HOME/.cache/rdp-windows.log"
exec >"$LOG" 2>&1   # Ausgabe ins Log statt in eine Konsole

CONF="$HOME/.config/rdp-windows.conf"
RDP_HOST='' RDP_BENUTZER='' WOL_MAC='' WOL_BROADCAST=''
[[ -f $CONF ]] && . "$CONF"
if [[ -z $RDP_HOST || -z $RDP_BENUTZER ]]; then
  notify-send -i dialog-information "Windows RDP" "Bitte zuerst Rechner und Benutzer eintragen: $CONF"
  exit 1
fi

# --- Splash: zeigt "Verbinde mit Windows …" bis das RDP-Fenster erscheint ---
SPLASH_STATUS="$HOME/.cache/rdp-splash.status"
SPLASH_PID=
splash_on() {   # $1 = Statuszeile
  printf '%s\n' "$1" >"$SPLASH_STATUS"
  if [[ -z $SPLASH_PID ]] || ! kill -0 "$SPLASH_PID" 2>/dev/null; then
    "$HOME/.local/bin/rdp-splash.py" "$SPLASH_STATUS" &
    SPLASH_PID=$!
  fi
}
splash_off() {
  [[ -n $SPLASH_PID ]] && kill "$SPLASH_PID" 2>/dev/null
  SPLASH_PID=
}
trap splash_off EXIT

splash_on "Rechner wird geweckt …"

[[ -n $WOL_MAC ]] && wakeonlan ${WOL_BROADCAST:+-i "$WOL_BROADCAST"} "$WOL_MAC"

# Passwort aus dem Linux-Schlüsselbund holen (Eintrag "windows-rdp")
if ! RDP_PW=$("$HOME/.local/bin/keyring-secret" lookup windows-rdp); then
  splash_off
  notify-send -i dialog-error "Windows RDP" "Passwort nicht im Schlüsselbund gefunden. Details: $LOG"
  exit 1
fi

MAX_TRIES=3       # Anzahl Verbindungsversuche
RETRY_DELAY=5     # Sekunden Wartezeit zwischen den Versuchen
MIN_SESSION=15    # Lief die Sitzung kürzer als so viele Sekunden, gilt sie als fehlgeschlagen

for ((try = 1; try <= MAX_TRIES; try++)); do
  start=$SECONDS
  splash_on "Verbindungsversuch $try von $MAX_TRIES"

  xfreerdp3 /v:"$RDP_HOST" \
    /u:"$RDP_BENUTZER" \
    /sec:nla \
    '/auth-pkg-list:none,ntlm' \
    /f \
    /p:"$RDP_PW" \
    /floatbar \
    /clipboard \
    /audio-mode:0 \
    /microphone:sys:pulse \
    /cert:ignore &
  rdp_pid=$!

  # Warten, bis xfreerdp ein sichtbares Fenster hat (oder sich beendet), dann Splash weg
  while kill -0 "$rdp_pid" 2>/dev/null; do
    if xdotool search --onlyvisible --pid "$rdp_pid" >/dev/null 2>&1 ||
       xdotool search --onlyvisible --classname 'freerdp' >/dev/null 2>&1; then
      splash_off
      break
    fi
    sleep 0.3
  done

  wait "$rdp_pid"
  rc=$?

  # Erfolgreich beendet oder Sitzung lief lange genug -> nicht erneut verbinden
  if (( rc == 0 || SECONDS - start >= MIN_SESSION )); then
    exit "$rc"
  fi

  if (( try < MAX_TRIES )); then
    echo "Verbindung fehlgeschlagen (Exit-Code $rc), neuer Versuch in ${RETRY_DELAY}s ($((try + 1))/$MAX_TRIES)..." >&2
    sleep "$RETRY_DELAY"
  fi
done

splash_off
notify-send -i dialog-error "Windows RDP" "Verbindung fehlgeschlagen (Exit-Code $rc). Details: $LOG"
exit "$rc"
