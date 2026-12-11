#!/usr/bin/env bash
# Startet die Gemini-App (Brave PWA) oder holt ein bestehendes Fenster nach vorne.

APP_ID="gdfaincndogidkdcdkhapmbffkckdkhn"

# Brave-PWAs haben eine WM_CLASS mit der App-ID, z.B. "brave-<app-id>-Default.Brave-browser"
win_id=$(wmctrl -lx | awk -v cls="${APP_ID}" 'tolower($3) ~ tolower(cls) {print $1; exit}')

if [[ -n "$win_id" ]]; then
    wmctrl -i -R "$win_id"
else
    exec /opt/brave.com/brave/brave-browser --profile-directory=Default --app-id="$APP_ID" >/dev/null 2>&1
fi
