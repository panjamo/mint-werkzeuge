# mint-werkzeuge

Kleine Helfer für Linux Mint mit Cinnamon (X11), nach Themen geordnet. Jedes Thema lässt sich einzeln einrichten.

| Thema | Was es kann |
|---|---|
| `fenster` | Programme per Kürzel starten oder nach vorne holen, Fenster zentrieren, FSearch-Treffer im Double Commander zeigen |
| `medien` | kopierte Videolinks sofort in mpv abspielen, Medientasten für den gerade spielenden Player, mpv merkt sich Film und Stelle |
| `sysup` | aktualisiert täglich Programme, die nicht über apt kommen |
| `email` | öffnet einen als Textdatei geschriebenen Entwurf als fertiges Thunderbird-Fenster (sendet nie selbst) |
| `system` | Passwörter im Schlüsselbund (`keyring-secret`), Synology-NAS einbinden, Erinnerung an überfällige Sicherungen und alle drei Monate an ein Abbild der Systemplatte |
| `google-drive` | Google Drives als Ordner ein- und aushängen |
| `rdp` | Windows-Rechner wecken und per Remotedesktop verbinden |
| `macbook` | Tastaturlicht und Energieprofil beim Start setzen |

## Tastenkürzel

| Kürzel | Aktion |
|---|---|
| `Super+G` / `Super+Shift+G` | Gemini / Brave |
| `Super+K` | KeePassXC |
| `Ctrl+Super+G` | Claude Code im Terminal |
| `Ctrl+Super+D` | Double Commander |
| `Ctrl+Shift+Alt+E` | FSearch |
| `Alt+Super+C` | aktives Fenster zentrieren |
| `F8` in mpv | Playlist anzeigen |

## Einrichten

Für Linux Mint / Ubuntu. Als normaler Benutzer, ohne sudo:

```bash
git clone https://github.com/panjamo/mint-werkzeuge.git
cd mint-werkzeuge
./install.sh --pruefen   # zeigt nur, was fehlt
./install.sh             # richtet ein
```

Das Skript fragt, bevor es Pakete installiert oder Timer einschaltet, und lässt sich beliebig oft ausführen. Vorhandene andere Dateien
legt es als `.vorher` beiseite. Was von Hand zu tun bleibt, steht am Ende der Ausgabe.

Ohne Angabe wird je Thema gefragt. Einzelne Themen: `./install.sh fenster medien`. Die Themen `google-drive`, `rdp` und `macbook`
hängen an eigenen Konten oder Geräten und müssen immer ausdrücklich genannt werden.

## Eigene Werte

Persönliches gehört nicht ins Repo. `install.sh` legt diese Dateien mit Erklärung und Beispiel an und lässt vorhandene in Ruhe:

| Datei | Inhalt |
|---|---|
| `~/.config/google-drive.conf` | Google-Konten und Ordner |
| `~/.config/rdp-windows.conf` | Adresse, Benutzer und MAC des Windows-Rechners |
| `~/.config/email-oeffnen.conf` | Standard-Absender |

Passwörter liegen im Schlüsselbund: `keyring-secret store DIENST BEZEICHNUNG`

## Von Hand

CopyQ-Befehl für kopierte Videolinks (F6 in CopyQ, einfügen, Pfad anpassen):

```
[Command]
Name=Medien-URL in mpv
Match=^\\s*https?:\\/\\/\\S+\\s*$
Input=text/plain
Automatic=true
Command=/home/BENUTZER/.local/bin/clip-mpv.sh
```

Alias für `~/.bashrc`, um alles sofort zu aktualisieren:

```bash
alias sysup='deno upgrade; yt-dlp -U; ~/.local/bin/simpmusic-update.sh; ~/.local/bin/signal-cli-update.sh; rclone selfupdate; claude update; ~/.local/bin/opt-update.sh'
```

`mpv.conf` ist auf einen Intel HD 6000 und 1440x900 abgestimmt, auf anderen Rechnern `hwdec` und `ytdl-format` anpassen.

## Aufbau

Je Thema ein Ordner, darin `bin/`, `config/`, `systemd/`, `desktop/`, `icons/`, soweit nötig.
Installiert werden Verknüpfungen in dieses Repo: Den Ordner also behalten und Änderungen hier machen, sie wirken sofort.
Ausnahme sind die Vorlagen in `desktop/` (`@HOME@`), nach deren Änderung `./install.sh` nochmals ausführen.

## Lizenz

[MIT](LICENSE)

---

Entstanden mit [Claude Code](https://claude.com/claude-code). `einrichten.sh` enthält die Funktionen von `install.sh` und ist in allen
meinen Repos gleich.
