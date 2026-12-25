#!/usr/bin/env python3
"""Öffnet einen E-Mail-Entwurf (MD-Datei) als fertig ausgefülltes Thunderbird-Fenster.

    email_oeffnen.py Entwurf.md

Gesendet wird nichts, das macht man selbst im Fenster.

Aufbau des Entwurfs:
    Status: Entwurf …
    **Von:** adresse            (optional, sonst aus ~/.config/email-oeffnen.conf)
    **An:** adresse (Notiz)     (mehrere mit Komma; Text ohne @ wird ignoriert)
    **Kopie:** adresse          (optional)
    **Betreff:** …
    **Anhang:** `pfad`          (optional, auch **Anhänge:** mit Liste; absolut, mit ~ oder
                                 ab Projektordner bzw. Ordner des Entwurfs)
    ## Text
    Reiner Text bis zum Dateiende

Optionen: --pruefen zeigt nur an, --trotzdem öffnet auch schon gesendete Entwürfe.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

CONF = Path.home() / ".config/email-oeffnen.conf"  # Zeile „absender = adresse“
ADRESSE = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")


def abbruch(text):
    sys.exit(f"Abbruch: {text}")


def standard_absender():
    """Adresse aus CONF; ohne Eintrag None, dann nimmt Thunderbird seine Standard-Identität."""
    text = CONF.read_text(encoding="utf-8") if CONF.is_file() else ""
    m = re.search(r"^[ \t]*absender[ \t]*=[ \t]*(\S+)", text, re.M)
    return m.group(1) if m else None


def feld(kopf, name):
    """Inhalt von **Name:** bis zum nächsten Feld."""
    m = re.search(rf"^\*\*{name}:\*\*(.*?)(?=^\*\*[^*\n]+:\*\*|\Z)", kopf, re.M | re.S)
    return m.group(1).strip() if m else ""


def identitaet(adresse):
    """Kennung (id1, id2 …) der Absenderadresse in Thunderbird."""
    muster = re.compile(r'"mail\.identity\.(id\d+)\.useremail", "([^"]+)"')
    for prefs in Path.home().glob(".thunderbird/*/prefs.js"):
        for kennung, mail in muster.findall(prefs.read_text(encoding="utf-8")):
            if mail.lower() == adresse.lower():
                return kennung
    abbruch(f"Absender {adresse} ist in Thunderbird nicht eingerichtet.")


def anhang(pfad, entwurf):
    """Sucht ab dem Ordner des Entwurfs aufwärts bis zum Projektordner (.git)."""
    p = Path(pfad).expanduser()
    if p.is_absolute():
        treffer = [p]
    else:
        treffer = []
        for ordner in entwurf.resolve().parents:
            treffer.append(ordner / p)
            if (ordner / ".git").exists() or ordner == Path.home():
                break
    for t in treffer:
        if t.is_file():
            return t
    abbruch(f"Anhang nicht gefunden: {pfad}")


def wert(text):
    # Thunderbird beendet einen Wert bei ' vor einem Komma, darum typografisch ersetzen.
    return "'" + text.replace("'", "’") + "'"


def main():
    p = argparse.ArgumentParser(description="Entwurf in Thunderbird öffnen")
    p.add_argument("entwurf", type=Path)
    p.add_argument("--pruefen", action="store_true")
    p.add_argument("--trotzdem", action="store_true")
    a = p.parse_args()

    inhalt = a.entwurf.read_text(encoding="utf-8")
    teile = re.split(r"^## Text[ \t]*\n", inhalt, maxsplit=1, flags=re.M)
    if len(teile) != 2 or not teile[1].strip():
        abbruch("Abschnitt „## Text“ fehlt oder ist leer.")
    kopf, text = teile[0], teile[1].strip() + "\n"

    if re.search(r"^Status:\s*\**gesendet", kopf, re.M | re.I) and not (a.trotzdem or a.pruefen):
        abbruch("Der Entwurf ist als gesendet markiert (--trotzdem öffnet ihn dennoch).")

    von = (ADRESSE.findall(feld(kopf, "Von")) or [standard_absender()])[0]
    an = ADRESSE.findall(feld(kopf, "An"))
    kopie = ADRESSE.findall(feld(kopf, "Kopie"))
    betreff = feld(kopf, "Betreff")
    if not an:
        abbruch("Im Feld „An“ steht keine E-Mail-Adresse.")
    if not betreff or "\n" in betreff:
        abbruch("Der Betreff fehlt oder ist mehrzeilig.")

    roh = feld(kopf, "Anhang") + "\n" + feld(kopf, "Anhänge")
    anhaenge = [anhang(x, a.entwurf) for x in re.findall(r"`([^`]+)`", roh)]
    if roh.strip() and not anhaenge:
        abbruch("Anhänge müssen als `pfad` in Backticks stehen.")

    print(f"Von:     {von or '(Standard in Thunderbird)'}\nAn:      {', '.join(an)}\nKopie:   {', '.join(kopie) or '-'}\nBetreff: {betreff}")
    for datei in anhaenge:
        print(f"Anhang:  {datei.name} ({datei.stat().st_size // 1024} KB)")
    print(f"Text:    {len(text)} Zeichen")

    angaben = [f"preselectid={identitaet(von)}"] if von else []
    angaben += ["format=text", f"to={wert(', '.join(an))}"]
    if kopie:
        angaben.append(f"cc={wert(', '.join(kopie))}")
    angaben += [f"subject={wert(betreff)}", f"body={wert(text)}"]
    if anhaenge:
        angaben.append(f"attachment={wert(','.join(d.as_uri() for d in anhaenge))}")

    if a.pruefen:
        return
    subprocess.Popen(["thunderbird", "-compose", ",".join(angaben)], start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("Thunderbird-Fenster wird geöffnet. Gesendet wird nichts.")


if __name__ == "__main__":
    main()
