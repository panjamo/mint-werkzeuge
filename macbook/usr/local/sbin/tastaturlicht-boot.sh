#!/bin/bash
# Setzt das Tastaturlicht am Anmeldebildschirm neu auf den gemerkten Wert.
# systemd-backlight schreibt ihn beim Booten, das Licht bleibt aber aus.
# Mehrere Versuche, weil unklar ist, ab wann die Hardware den Wert annimmt. Endet danach.
led=/sys/class/leds/smc::kbd_backlight/brightness
for pause in 0 2 3; do
  sleep "$pause"
  wert=$(cat "$led") || exit 1
  [ "$wert" -gt 0 ] || exit 0    # war bewusst aus: aus lassen
  echo $((wert - 1)) > "$led"
  sleep 0.2
  echo "$wert" > "$led"
done
