#!/usr/bin/env python3
"""Kleiner Splash für rdp-windows.sh: zeigt an, dass die Verbindung aufgebaut wird.

Aufruf: rdp-splash.py STATUSDATEI
Der Text in STATUSDATEI wird alle 0,5 s als Unterzeile angezeigt.
Das Script rdp-windows.sh beendet den Splash, sobald das RDP-Fenster da ist.
Klick oder Esc schließt ihn von Hand; nach 3 Minuten verschwindet er von selbst.
"""
import sys

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402

STATUS_FILE = sys.argv[1] if len(sys.argv) > 1 else None
TIMEOUT_S = 180

CSS = b"""
window { background: transparent; }
.card {
  background: rgba(30, 32, 38, 0.94);
  border-radius: 16px;
  padding: 26px 34px;
}
.title  { color: #ffffff; font-size: 17px; font-weight: bold; }
.status { color: #b8bcc6; font-size: 12px; }
"""


def read_status():
    try:
        with open(STATUS_FILE, encoding="utf-8") as f:
            return f.read().strip()
    except (OSError, TypeError):
        return ""


win = Gtk.Window(title="Windows RDP")
win.set_decorated(False)
win.set_keep_above(True)
win.set_skip_taskbar_hint(True)
win.set_skip_pager_hint(True)
win.set_type_hint(Gdk.WindowTypeHint.SPLASHSCREEN)
win.set_position(Gtk.WindowPosition.CENTER)
win.set_app_paintable(True)
visual = win.get_screen().get_rgba_visual()
if visual:
    win.set_visual(visual)

provider = Gtk.CssProvider()
provider.load_from_data(CSS)
Gtk.StyleContext.add_provider_for_screen(
    Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
)

card = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=20)
card.get_style_context().add_class("card")

icon = Gtk.Image.new_from_icon_name("preferences-desktop-remote-desktop", Gtk.IconSize.DIALOG)
icon.set_pixel_size(48)
card.pack_start(icon, False, False, 0)

texts = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
texts.set_valign(Gtk.Align.CENTER)
title = Gtk.Label(label="Verbinde mit Windows …", xalign=0)
title.get_style_context().add_class("title")
status = Gtk.Label(label="", xalign=0)
status.get_style_context().add_class("status")
texts.pack_start(title, False, False, 0)
texts.pack_start(status, False, False, 0)
card.pack_start(texts, True, True, 0)

spinner = Gtk.Spinner()
spinner.set_size_request(28, 28)
spinner.start()
card.pack_start(spinner, False, False, 0)

win.add(card)


def refresh():
    status.set_text(read_status())
    return True


refresh()
GLib.timeout_add(500, refresh)
GLib.timeout_add_seconds(TIMEOUT_S, Gtk.main_quit)

win.add_events(Gdk.EventMask.BUTTON_PRESS_MASK)
win.connect("button-press-event", lambda *_: Gtk.main_quit())
win.connect("key-press-event", lambda _w, e: e.keyval == Gdk.KEY_Escape and Gtk.main_quit())
win.connect("destroy", Gtk.main_quit)
win.show_all()
Gtk.main()
