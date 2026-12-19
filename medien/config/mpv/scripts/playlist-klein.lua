-- F8: Playlist in kleiner Schrift anzeigen (nochmal F8 = ausblenden).
-- Der mpv-Standard nutzt die große OSD-Schrift (55).
local SCHRIFT = 20   -- Schriftgröße, bezogen auf 720 Zeilen Fensterhöhe
local ZEILEN  = 30   -- höchstens so viele Einträge, rund um den aktuellen
local DAUER   = 5    -- Sekunden bis zum Ausblenden

local overlay = mp.create_osd_overlay("ass-events")
local sichtbar = false
local timer

local function aus()
    sichtbar = false
    timer:kill()
    overlay:remove()
end
timer = mp.add_timeout(DAUER, aus)
timer:kill()

local function name(e)
    local n = e.title
    if not n then
        n = e.filename
        if not n:find("://") then n = n:match("([^/]+)/*$") or n end
    end
    -- ASS-Sonderzeichen entschärfen
    return (n:gsub("\\", "\\\226\129\160"):gsub("{", "\\{"):gsub("\n", " "))
end

local function zeigen()
    local pl = mp.get_property_native("playlist", {})
    local n, akt = #pl, 1
    for i, e in ipairs(pl) do if e.current then akt = i end end
    local von = math.max(1, math.min(akt - math.floor(ZEILEN / 2), n - ZEILEN + 1))
    local bis = math.min(n, von + ZEILEN - 1)

    local stil = string.format("{\\an7\\pos(20,15)\\q2\\fs%d\\bord1.5\\shad0}", SCHRIFT)
    local z = { string.format("{\\b1}Playlist %d/%d{\\b0}", akt, n) }
    for i = von, bis do
        local t = i .. ".  " .. name(pl[i])
        if i == akt then t = "{\\b1\\c&H00D7FF&}" .. t .. "{\\b0\\c&HFFFFFF&}" end
        z[#z + 1] = t
    end
    overlay.data = stil .. table.concat(z, "\\N")
    overlay:update()
    sichtbar = true
    timer:kill()
    timer:resume()
end

mp.add_key_binding("F8", "playlist-klein", function()
    if sichtbar then aus() else zeigen() end
end)
-- bei Dateiwechsel die Markierung nachziehen
mp.register_event("file-loaded", function() if sichtbar then zeigen() end end)
