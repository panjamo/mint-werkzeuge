#!/bin/bash
# Medientasten für den Player, der gerade spielt (MPRIS).
# Aufruf: media-playpause.sh [playpause|next|previous|stop]
# Liegt in Cinnamon auf den XF86Audio-Tasten (custom9 bis custom12).
# Läuft nur beim Tastendruck, kein Hintergrundprozess.

action=${1:-playpause}
case $action in playpause|next|previous|stop) ;; *) echo "Unbekannt: $action" >&2; exit 2 ;; esac

PREFIX=org.mpris.MediaPlayer2
OBJ=/org/mpris/MediaPlayer2
state="${XDG_RUNTIME_DIR:-$HOME/.cache}/media-playpause.last"

bus() { busctl --user --timeout=1 "$@" 2>/dev/null; }

# Hypnotix kennt kein MPRIS, lässt sich aber über mpvs Steuer-Socket bedienen
# (Hypnotix-Einstellung mpv-options: input-ipc-server=...).
HYP_SOCK="${HYP_SOCK:-/run/user/$UID/hypnotix-mpv.sock}"
hypnotix() {    # status | Pause | Play | Stop
    [[ -S $HYP_SOCK ]] || return 1
    python3 -I - "$HYP_SOCK" "$1" 2>/dev/null <<'PY'
import json, socket, sys
s = socket.socket(socket.AF_UNIX)
s.settimeout(1)
s.connect(sys.argv[1])
f = s.makefile("rw")
def cmd(*args):
    f.write(json.dumps({"command": args, "request_id": 7}) + "\n")
    f.flush()
    for line in f:
        reply = json.loads(line)
        if reply.get("request_id") == 7 and "error" in reply:
            return reply
    sys.exit(1)
action = sys.argv[2]
if action == "status":
    if cmd("get_property", "idle-active").get("data"):
        print("Stopped")
    else:
        print("Paused" if cmd("get_property", "pause").get("data") else "Playing")
elif action == "Stop":
    sys.exit(cmd("stop")["error"] != "success")
else:
    sys.exit(cmd("set_property", "pause", action == "Pause")["error"] != "success")
PY
}

send() {
    if [[ $1 == hypnotix ]]; then hypnotix "$2"
    else bus call "$1" "$OBJ" "$PREFIX.Player" "$2" >/dev/null; fi
}

# Gleichzeitige Auslösungen nacheinander abarbeiten
exec 9>"$state.lock"
flock -w 3 9 || exit 1

last=$(cat "$state" 2>/dev/null)
playing=() first_paused= resume=

while read -r name _; do
    # KDE Connect = Player auf dem Handy, nicht gemeint
    if [[ $name == hypnotix ]]; then
        status=$(hypnotix status)
    elif [[ $name == "$PREFIX".* && $name != "$PREFIX".kdeconnect* ]]; then
        status=$(bus get-property "$name" "$OBJ" "$PREFIX.Player" PlaybackStatus)
    else
        continue
    fi
    case $status in
        *Playing*) playing+=("$name") ;;
        *Paused*)
            [[ -n $first_paused ]] || first_paused=$name
            [[ $name == "$last" ]] && resume=$name ;;
        *Stopped*)
            # Das Radio-Applet kennt kein "Paused"
            [[ $name == "$last" && $name == *.fmradio ]] && resume=$name ;;
    esac
done < <(bus list --no-legend --no-pager; echo hypnotix)

target=${resume:-$first_paused}     # falls gerade nichts spielt

can() {     # can <Player> CanGoNext|CanGoPrevious
    [[ $1 != hypnotix && $(bus get-property "$1" "$OBJ" "$PREFIX.Player" "$2") == "b true" ]]
}

skip() {    # skip Next|Previous: genau ein Player, spielende zuerst
    (( ${#playing[@]} )) || playing=($target)
    for name in "${playing[@]}"; do
        can "$name" "CanGo$1" && { send "$name" "$1"; return; }
    done
}

case $action in
    playpause)
        if (( ${#playing[@]} )); then
            for name in "${playing[@]}"; do
                send "$name" Pause && printf '%s\n' "$name" > "$state"
            done
        elif [[ -n $target ]]; then
            send "$target" Play
        fi ;;
    next)     skip Next ;;
    previous) skip Previous ;;
    stop)
        (( ${#playing[@]} )) || playing=($target)
        for name in "${playing[@]}"; do send "$name" Stop; done ;;
esac
exit 0
