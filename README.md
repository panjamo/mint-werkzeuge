# linux-werkzeuge

Kleine Helfer für Linux Mint / Cinnamon (X11), nach Themen geordnet.

**Nicht ungeprüft veröffentlichen:** `google-drive/`, `rdp/` und `email/` enthalten private Mailadressen, Rechner- und
MAC-Adressen, auch in der Git-Geschichte.

| Thema | Inhalt | Kürzel |
|---|---|---|
| `fenster` | Programme starten oder nach vorne holen, Fenster zentrieren, FSearch → Double Commander | `Super+G` Gemini, `Super+Shift+G` Brave, `Super+K` KeePassXC, `Ctrl+Super+G` Claude Code, `Ctrl+Super+D` Double Commander, `Alt+Super+C` zentrieren, `Ctrl+Shift+Alt+E` FSearch |
| `medien` | mpv-Einstellungen und Skripte, Medientasten, kopierte Videolinks in mpv | Medientasten, in mpv F8 Playlist |
| `sysup` | Programme außerhalb von apt aktualisieren | Alias `sysup` |
| `email` | E-Mail-Entwurf als Thunderbird-Fenster öffnen | |
| `system` | `keyring-secret`, NAS einbinden, an Sicherung erinnern | |
| `google-drive` | Drives per rclone und GVFS einbinden | |
| `rdp` | Windows-Rechner wecken und verbinden | |
| `macbook` | Tastaturlicht und Energieprofil beim Start | |

`./install.sh fenster sysup` richtet einzelne Themen ein, ohne Angabe wird je Thema gefragt.
`google-drive`, `rdp` und `macbook` hängen an bestimmten Konten oder Geräten und müssen immer ausdrücklich genannt werden.

CopyQ-Befehl für `clip-mpv.sh` (in CopyQ F6, „Befehle laden“ oder einfügen):

```
[Command]
Name=Medien-URL in mpv
Match=^\\s*https?:\\/\\/\\S+\\s*$
Input=text/plain
Automatic=true
Command=bash -c "exec ~/.local/bin/clip-mpv.sh"
```

Alias für `~/.bashrc`:

```
alias sysup='deno upgrade; yt-dlp -U; ~/.local/bin/simpmusic-update.sh; ~/.local/bin/signal-cli-update.sh; rclone selfupdate; claude update; ~/.local/bin/opt-update.sh'
```

## Einrichten

```
./install.sh --pruefen   # zeigt nur, was fehlt
./install.sh             # richtet ein, fragt vor sudo und vor dem Einschalten von Timern
```

Beliebig oft ausführbar. Vorhandene andere Dateien werden als `.vorher` beiseitegelegt. Passwörter und Schlüssel
sind nie im Repo; was von Hand nötig ist, steht am Ende der Ausgabe. `einrichten.sh` enthält die gemeinsamen
Funktionen und ist in allen Repos gleich.

## Aufbau

Ein Ordner je Thema, darin `bin/` → `~/.local/bin/`, `systemd/` → `~/.config/systemd/user/`, `desktop/` → `~/.local/share/applications/`,
`icons/` → `~/.local/share/icons/`, `config/` → `~/.config/`. Die Dateien in `macbook/` gehören root und werden kopiert, nicht verknüpft.

Änderungen immer hier machen, nicht die Verknüpfungen ersetzen (z. B. mit `sed -i`). Sie wirken sofort.
`.desktop`-Dateien sind Vorlagen (`@HOME@`): nach Änderungen `./install.sh` ausführen.

## Geschichte

Entstanden mit Claude Code. Die Commits vor dem 25.12.2026 sind nachträglich aus alten Sessions wiederhergestellt; Zwischenstände innerhalb weniger Minuten sind zusammengefasst.

Lücken: Von `brave-focus.sh`, `close-all-windows.sh` und `mount-gdrive.sh` ist die Entstehung nicht belegt. Frühere Stände von
`rdp-windows.sh` fehlen absichtlich, weil darin noch ein Passwort stand.
