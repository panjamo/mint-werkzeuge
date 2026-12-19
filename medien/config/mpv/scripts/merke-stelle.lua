-- Merkt sich die Stelle in jedem Film: beim Beenden UND beim Wechsel in der
-- Playlist (save-position-on-quit allein kann nur das Beenden).
-- Gespeichert wird in ~/.local/state/mpv/watch_later
--
-- Außerdem: Eine Playlist-Datei (m3u) startet mit dem zuletzt gesehenen Film.
-- mpv selbst nähme den ERSTEN Eintrag der Liste, für den eine Stelle gemerkt ist.
-- Gespeichert in ~/.local/state/mpv/playlist-zuletzt (Playlist <Tab> Film)
local MIN_LAENGE = 300  -- Sekunden; Kürzeres (Musik, Clips) beginnt immer von vorne
local MIN_STELLE = 30   -- erst ab hier merken
local REST = 60         -- so kurz vor Schluss gilt der Film als gesehen
local ZULETZT = mp.command_native({ "expand-path", "~~state/playlist-zuletzt" })

local function absolut(pfad)
    if not pfad or pfad == "" then return nil end
    if pfad:find("^/") or pfad:find("://") then return pfad end
    return (mp.get_property("working-directory") or "") .. "/" .. pfad
end

local function lies()
    local t = {}
    local f = io.open(ZULETZT, "r")
    if not f then return t end
    for zeile in f:lines() do
        local liste, film = zeile:match("^([^\t]+)\t(.+)$")
        if liste then t[liste] = film end
    end
    f:close()
    return t
end

local function merke_film(liste, film)
    local t = lies()
    if t[liste] == film then return end
    t[liste] = film
    local f = io.open(ZULETZT .. ".neu", "w")
    if not f then return end
    for l, v in pairs(t) do f:write(l, "\t", v, "\n") end
    f:close()
    os.rename(ZULETZT .. ".neu", ZULETZT)
end

mp.add_hook("on_unload", 50, function()
    local dauer = mp.get_property_number("duration")
    local pos = mp.get_property_number("time-pos")
    if not dauer or dauer < MIN_LAENGE then return end
    local liste = absolut(mp.get_property("playlist-path"))
    local film = mp.get_property("path")
    if pos and pos >= MIN_STELLE and dauer - pos > REST then
        mp.command("write-watch-later-config")
        if liste then merke_film(liste, film) end
    else
        mp.command("delete-watch-later-config")
        -- zu Ende gesehen: beim nächsten Mal mit dem folgenden Film beginnen
        if liste and (not pos or dauer - pos <= REST) then
            local pl = mp.get_property_native("playlist", {})
            for i, e in ipairs(pl) do
                if e.filename == film and pl[i + 1] then
                    merke_film(liste, pl[i + 1].filename)
                    break
                end
            end
        end
    end
end)

-- Start einer Playlist-Datei: mpvs eigene Auswahl kurz abschalten (sie würde
-- dabei auch die Stelle des falschen Films löschen) und selbst springen.
local ziel
mp.add_hook("on_load", 5, function()
    if ziel then
        local film = ziel
        ziel = nil
        mp.set_property_bool("resume-playback", true)
        for i, e in ipairs(mp.get_property_native("playlist", {})) do
            if e.filename == film then
                mp.commandv("playlist-play-index", i - 1)
                return
            end
        end
        -- Film steht nicht mehr in der Liste: einfach vorne beginnen
    elseif mp.get_property_bool("resume-playback") then
        local film = lies()[absolut(mp.get_property("path"))]
        if film then
            ziel = film
            mp.set_property_bool("resume-playback", false)
        end
    end
end)
