-- Merkt sich die Stelle in jedem Film: beim Beenden UND beim Wechsel in der
-- Playlist (save-position-on-quit allein kann nur das Beenden).
-- Gespeichert wird in ~/.local/state/mpv/watch_later
local MIN_LAENGE = 300  -- Sekunden; Kürzeres (Musik, Clips) beginnt immer von vorne
local MIN_STELLE = 30   -- erst ab hier merken
local REST = 60         -- so kurz vor Schluss gilt der Film als gesehen

mp.add_hook("on_unload", 50, function()
    local dauer = mp.get_property_number("duration")
    local pos = mp.get_property_number("time-pos")
    if not dauer or dauer < MIN_LAENGE then return end
    if pos and pos >= MIN_STELLE and dauer - pos > REST then
        mp.command("write-watch-later-config")
    else
        mp.command("delete-watch-later-config")
    end
end)
