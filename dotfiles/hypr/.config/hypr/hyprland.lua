-- SAOS Desktop – Hyprland 0.57 (Lua-Konfiguration), <host>
-- Tokens: HANDOFF-fedora45-setup.md Phase 02b (bg 0b0b0d, linie 2a2a30, akzent 4d8dff / ff5fa2).
-- Syntax: /usr/share/hypr/stubs/hl.meta.lua, https://wiki.hypr.land/

---------------
-- MONITORE --
---------------

-- 1920x1080 physisch, 0.75 → 2560x1440 logisch (mehr Platz)
local laptop = {
    output   = "eDP-1",
    mode     = "1920x1080@60.01",
    position = "0x0",
    scale    = 0.75,
    disabled = false,  -- explizit, sonst bleibt ein vorheriges "disabled = true" hängen
}
hl.monitor(laptop)

-- Deckel zu + externer Monitor dran → nur extern. Ohne externen: eDP dunkel (dpms off),
-- kein Suspend (logind ignoriert den Deckel, siehe system/logind/10-immer-an.conf)
local function deckel_zu()
    local f = io.open("/proc/acpi/button/lid/LID/state")
    if not f then return false end
    local s = f:read("*a"); f:close()
    return s:find("closed") ~= nil
end
local function extern_dran()
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        if m.name ~= laptop.output then return true end
    end
    return false
end
-- Deckel zu: mit externem Monitor eDP abschalten; ohne nur den Bildschirm dunkel (dpms),
-- denn der Laptop geht nie in den Standby (logind: 10-immer-an.conf)
local function laptop_pruefen(zu)
    if zu == nil then zu = deckel_zu() end
    local extern = extern_dran()
    hl.monitor((zu and extern) and { output = laptop.output, disabled = true } or laptop)
    -- Deckel offen: Bildschirm immer an (auch wenn beim Abstecken der alte Monitor noch kurz gemeldet wird)
    if not zu then
        hl.dispatch(hl.dsp.dpms({ action = "on" }))
    elseif not extern then
        hl.dispatch(hl.dsp.dpms({ action = "off" }))
    end
end
hl.bind("switch:on:Lid Switch",  function () laptop_pruefen(true)  end, { locked = true })
hl.bind("switch:off:Lid Switch", function () laptop_pruefen(false) end, { locked = true })
laptop_pruefen()
-- Fallback für externe Monitore
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

-- Bildmodi für KTC + Koorui: Meta+F9 Lesen, F10 Video, F11 Gaming.
-- Meta+F12 schaltet im aktuellen Modus durch: Tag -> Grau -> Nacht -> Tag.
-- Die Stufe bleibt beim Moduswechsel erhalten (das Wetter ändert sich ja nicht).
--   hz           Bildrate (2560x1440 kann 60/120/144)
--   bit          Farbtiefe 8 oder 10. 10 Bit nur mit 60 Hz, bei 144 Hz sprengt es HDMI 2.0
--   hdr          true = HDR (kräftiger, normale Inhalte wirken matter)
--   vrr          FreeSync: 0 aus, 1 an, 2 nur im Vollbild
--   helligkeit   / saettigung: wie hell/bunt SDR-Inhalte im HDR sind (nur mit hdr)
--   stufen       je Stufe kelvin (6500 = neutral, kleiner = wärmer) und gamma in % (braucht hyprsunset)
local ktc = "desc:Shenzhen KTC Technology Group H27T7P"
-- Koorui (meldet sich als HKC 27E6CA): physisch 1920x1080, scale 0.75 → 2560x1440 logisch
-- wie der KTC, rechts daneben. Schaltet die Bildmodi mit, kann aber kein FreeSync.
local koorui = "desc:HKC OVERSEAS LIMITED 27E6CA"
local bildmodi = {
    -- weiß auf schwarz, Terminal: matt und warm, schont die Augen
    lesen  = { name = "Lesen",  hz = 144, bit = 8,  hdr = false, vrr = 0,
               stufen = { tag   = { kelvin = 5300, gamma = 85 },
                          grau  = { kelvin = 4700, gamma = 75 },
                          nacht = { kelvin = 3600, gamma = 60 } } },
    -- maximale Farbpracht: HDR, 10 Bit gegen Farbstreifen (dafür 60 Hz, reicht für Videos)
    video  = { name = "Video",  hz = 60,  bit = 10, hdr = true,  vrr = 2,
               helligkeit = 1.25, saettigung = 1.15,
               stufen = { tag   = { kelvin = 6500, gamma = 100 },
                          grau  = { kelvin = 6200, gamma = 95 },
                          nacht = { kelvin = 5000, gamma = 80 } } },
    gaming = { name = "Gaming", hz = 144, bit = 8,  hdr = true,  vrr = 1,
               helligkeit = 1.2, saettigung = 1.1,
               stufen = { tag   = { kelvin = 6500, gamma = 100 },
                          grau  = { kelvin = 6000, gamma = 95 },
                          nacht = { kelvin = 4800, gamma = 80 } } },
}
local stufen_reihe = { "tag", "grau", "nacht" }
local stufen_name  = { tag = "Tag", grau = "Grau", nacht = "Nacht" }
local aktiv = { modus = bildmodi.lesen, stufe = "tag" }

-- hyprsunset wirkt auf alle Bildschirme; läuft er nicht, wird er gestartet
local function sonne()
    local s = aktiv.modus.stufen[aktiv.stufe]
    hl.exec_cmd("sh -c 'command -v hyprsunset >/dev/null || exit 0; "
        .. "pgrep -x hyprsunset >/dev/null || { hyprsunset & sleep 0.5; }; "
        .. "hyprctl hyprsunset temperature " .. s.kelvin .. "; "
        .. "hyprctl hyprsunset gamma " .. s.gamma .. "'")
end

local function melden()
    hl.exec_cmd("notify-send -t 1500 -h string:x-canonical-private-synchronous:bildmodus "
        .. "'Bildmodus " .. aktiv.modus.name .. " · " .. stufen_name[aktiv.stufe] .. "'")
end

local function bildmodus(m, still)
    aktiv.modus = m
    hl.monitor({
        output        = ktc,
        mode          = "2560x1440@" .. m.hz,
        position      = "0x0",      -- links (KTC steht links auf dem Tisch)
        scale         = 1,
        vrr           = m.vrr ~= 0 and m.vrr or false,  -- 0 schaltet nicht zuverlässig aus
        cm            = m.hdr and "hdr" or "edid",
        bitdepth      = m.bit,
        sdrbrightness = m.hdr and m.helligkeit or 1,
        sdrsaturation = m.hdr and m.saettigung or 1,
    })
    hl.monitor({
        output        = koorui,
        -- max. 120 Hz: hängt am Anker-USB-C-Dock (nur 2 DP-Lanes), bei 144 Hz Link-Abbrüche (Test 14.12.)
        mode          = "1920x1080@" .. math.min(m.hz, 120),
        position      = "2560x0",   -- rechts vom KTC
        scale         = 0.75,
        vrr           = false,
        cm            = m.hdr and "hdr" or "edid",
        bitdepth      = m.bit,
        sdrbrightness = m.hdr and m.helligkeit or 1,
        sdrsaturation = m.hdr and m.saettigung or 1,
    })
    if still then return end
    sonne()
    melden()
end

-- Meta+F12: nächste Stufe, nur Wärme/Helligkeit, Monitor bleibt wie er ist (kein Flackern)
local function naechste_stufe()
    for i, st in ipairs(stufen_reihe) do
        if st == aktiv.stufe then
            aktiv.stufe = stufen_reihe[i % #stufen_reihe + 1]
            break
        end
    end
    sonne()
    melden()
end

-- Standard beim Start: Lesen/Tag. Kein Auto-HDR, sonst schaltet jedes Vollbild (F11) um
bildmodus(bildmodi.lesen, true)
-- Reload setzt den Monitor auf Lesen/Tag zurück, Wärme/Helligkeit ziehen mit
hl.on("config.reloaded", function () sonne() end)
hl.config({ render = { cm_auto_hdr = 0 } })

--------------
-- PROGRAMME --
--------------

local terminal = "kitty"

---------------
-- AUTOSTART --
---------------

-- Raster je Monitor (1:1 physisch), danach Visualizer: beide liegen auf der
-- Hintergrund-Ebene, das zuletzt erzeugte liegt oben → saos-viz nach swaybg
local bin = os.getenv("HOME") .. "/.local/bin/"
-- Reihenfolge = Stapel auf der Hintergrund-Ebene: Raster, Animation, Visualizer obenauf
local hintergrund = "sh -c '" .. bin .. "saos-bg & sleep 1; " .. bin .. "saos-anim start; sleep 0.5; " .. bin .. "saos-viz'"

hl.on("hyprland.start", function ()
    -- systemd-Sitzung: graphical-session.target an (braucht u. a. xdg-desktop-portal)
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd(hintergrund)
    hl.exec_cmd("qs")   -- Quickshell: Leiste, Sammelkachel, Benachrichtigungen (~/.config/quickshell)
    hl.exec_cmd("hypridle")
    hl.exec_cmd(bin .. "saos-bassboost wiederherstellen")
    hl.exec_cmd(bin .. "saos-bat-wache")
    hl.exec_cmd(bin .. "saos-pause")   -- friert Animation + Visualizer bei Vollbild ein
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
end)

hl.on("hyprland.shutdown", function ()
    hl.exec_cmd("systemctl --user stop hyprland-session.target")
end)

-- Monitor ein-/ausgesteckt: Raster für die neue Auflösung
hl.on("monitor.added",   function () laptop_pruefen(); hl.exec_cmd(hintergrund) end)
hl.on("monitor.removed", function () laptop_pruefen(); hl.exec_cmd(hintergrund) end)

-----------------
-- UMGEBUNG --
-----------------

hl.env("GTK_USE_PORTAL", "1")      -- GTK3-Apps: Öffnen/Speichern über das Portal (= saos-files)
hl.env("GDK_DEBUG", "portals")     -- GTK4-Apps: dasselbe
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

------------
-- OPTIK --
------------

hl.config({
    general = {
        gaps_in     = 0,
        gaps_out    = 0,
        border_size = 1,
        col = {
            active_border   = { colors = {"rgb(ff3c50)", "rgb(ff5fa2)", "rgb(a05aff)", "rgb(4d8dff)"}, angle = 45 },   -- SAOS-Verlauf
            inactive_border = "rgb(2a2a30)",
        },
        allow_tearing    = false,
        resize_on_border = true,   -- Rand zwischen Kacheln ziehen = Größe ändern
        layout           = "master",
    },

    decoration = {
        rounding    = 0,
        dim_special = 0.6,
        shadow = { enabled = false },
        blur   = { enabled = false },
    },

    -- keine Animationen: Fenster/Arbeitsflächen wechseln sofort
    animations = {
        enabled = false,
    },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(0b0b0d)",
    },

    -- wie Krohnkite: Master rechts, jedes weitere Fenster kommt links in den Stapel
    master = {
        orientation    = "right",
        new_status     = "slave",
        mfact          = 0.55,
        drop_at_cursor = true,
    },
})


------------
-- EINGABE --
------------

hl.config({
    input = {
        kb_layout  = "de",
        kb_variant = "",
        kb_model   = "pc105",
        kb_options = "",
        kb_rules   = "",
        follow_mouse = 1,
        sensitivity  = 0,
        -- dynamisch: langsam ~0.35x (Aim), schnell 1.3x (Mitte->Ecke = ganzer Screen)
        accel_profile = "custom 2 0 0.7 2.6 6 10.4 13",
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-----------------
-- TASTEN --
-----------------
-- Ursprünglich aus ~/Schreibtisch/Shortcuts.txt (KDE + Krohnkite), Stand saos-desktop 12/2026.
-- Neu 13.12.2026: Emacs statt Zed (16.12.: Zed wieder auf Meta+Z, Emacs auf Meta+Shift+Z), mc statt Dolphin, Meta+Space frei, Meta+# Sammelkachel, Ring in Quickshell.

local mod = "SUPER"
local app = os.getenv("HOME") .. "/.local/bin/saos-app"

-- Apps: Meta+X = hinspringen / durchschalten (startet, wenn nicht offen),
--       Meta+Shift+X = neues Fenster
local apps = {
    { key = "Return", class = "^kitty$",                    cmd = "kitty" },
    { key = "B",      class = "^brave-browser$",            cmd = "brave-browser" },
    { key = "Z",      class = "^dev\\.zed\\.Zed$",            cmd = "zed", neu = false },  -- Meta+Z: Zed (seit 16.12.)
    { key = "SHIFT + Z", class = "^emacs$",                 cmd = "emacs", neu = false },  -- Meta+Shift+Z: Emacs
    { key = "N",      class = "^saos-files$",               cmd = os.getenv("HOME") .. "/.local/bin/saos-files" },
}
for _, a in ipairs(apps) do
    hl.bind(mod .. " + " .. a.key,             hl.dsp.exec_cmd(app .. " '" .. a.class .. "' " .. a.cmd))
    if a.neu ~= false then
        hl.bind(mod .. " + SHIFT + " .. a.key, hl.dsp.exec_cmd(a.cmd))
    end
end

-- Meta+W: Regen (zufälliger Satz) <-> Uhr, setzt Dichte zurück; Meta+Alt+W: mehr Regen (max 5×);
-- Meta+Shift+W: aus (nur Visualizer)
hl.bind(mod .. " + W",           hl.dsp.exec_cmd(bin .. "saos-anim next"))
hl.bind(mod .. " + ALT + W",     hl.dsp.exec_cmd(bin .. "saos-anim mehr"))
hl.bind(mod .. " + CTRL + W",    hl.dsp.exec_cmd(bin .. "saos-viz toggle"))   -- Visualizer aus-/einblenden
hl.bind(mod .. " + SHIFT + W",   hl.dsp.exec_cmd(bin .. "saos-anim off"))
-- Meta+Space bleibt frei (kein Launcher). Podman-Übersicht liegt im Ring (Meta+Shift+Space).
hl.bind(mod .. " + O",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-oskalizer")) -- Meta+O: Oskalizer als Kachel
-- Desktop: zur ersten leeren Arbeitsfläche, nochmal = zurück
hl.bind(mod .. " + E", function ()
    local ws = hl.get_active_workspace()
    if ws and ws.is_empty then
        hl.dispatch(hl.dsp.focus({ workspace = "previous" }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = "empty" }))
    end
end)
hl.bind(mod .. " + SHIFT + T",   hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-timer"))
hl.bind(mod .. " + ssharp",      hl.dsp.exec_cmd("kitty --class saos-todo -e " .. os.getenv("HOME") .. "/.local/bin/todo.py"))  -- Meta+ß: Todos
hl.bind(mod .. " + Escape",      hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-lock"))   -- Meta+Esc: sperren
-- Meta+Entf: Bildschirm aus/an. Solange er aus ist, sind Tastatur (Submap mit catchall) und
-- Zeigegeräte gesperrt, nur Meta+Entf geht. Global: hypridle ruft bildschirm_an() nach dem Standby.
local function zeiger(an)
    for _, d in ipairs(hl.get_devices()) do
        if d.name and (d.type == "pointer" or d.type == "touch" or d.type == "tablet") then
            hl.device({ name = d.name, enabled = an })
        end
    end
end
function bildschirm_an()
    zeiger(true)
    hl.dispatch(hl.dsp.submap("reset"))
    hl.dispatch(hl.dsp.dpms({ action = "on" }))
end
function bildschirm_aus()
    zeiger(false)
    hl.dispatch(hl.dsp.submap("bildschirm-aus"))
    hl.dispatch(hl.dsp.dpms({ action = "off" }))
end
hl.define_submap("bildschirm-aus", function ()
    hl.bind(mod .. " + Delete", bildschirm_an, { locked = true })
    hl.bind("catchall", hl.dsp.no_op(), { locked = true })
end)
hl.bind(mod .. " + Delete", bildschirm_aus, { locked = true })
hl.bind(mod .. " + odiaeresis",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile bt"))  -- Meta+Ö
hl.bind(mod .. " + udiaeresis",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile bat")) -- Meta+Ü
hl.bind(mod .. " + adiaeresis",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile net")) -- Meta+Ä
hl.bind(mod .. " + numbersign",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile sammel"))  -- Meta+#: Auswahl NET/BT/VOL/BAT, darunter die echten Kacheln
hl.bind(mod .. " + dead_acute",  hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile keys"))  -- Meta+´: Spickzettel (Auswahl pro Programm)
hl.bind(mod .. " + SHIFT + dead_grave", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile keys"))  -- Meta+` (Shift+´) dasselbe
hl.bind(mod .. " + dead_circumflex", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile ports")) -- Meta+^: offene Ports
hl.bind(mod .. " + S",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile sys"))   -- Meta+S: Systemmonitor
hl.bind(mod .. " + V",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-tile v"))  -- Meta+V: Tabs SANDBOX/WORKFLOWS/AGENTS (saos-v-tile)
hl.bind(mod .. " + X",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-logs sec"))   -- Meta+X: Security-Punkte (update.logs)
hl.bind(mod .. " + C",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-logs tec"))   -- Meta+C: Tech-Updates weekly (update.logs)
hl.bind(mod .. " + SHIFT + space", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-ring")) -- Ring über alle Kacheln
-- YT: eigenes YouTube-Fenster (saos-yt, apps/yt-skin); läuft es schon: hinspringen
hl.bind(mod .. " + Y",           hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-yt"))
hl.bind(mod .. " + SHIFT + Y",   hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-ytl"))   -- YT lokal: Player für ~/Musik/YT
hl.bind(mod .. " + F1",          hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/saos-yt-mark"))  -- Meta+F1: YT-Timestamp auf/zu, von überall
hl.bind(mod .. " + F4",          hl.dsp.window.close())   -- Meta+F4: Fenster schließen
-- Notausgang: Hyprland beenden
hl.bind(mod .. " + SHIFT + Escape", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Arbeitsflächen 1–5
for i = 1, 5 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Fokus und Verschieben: Pfeile oder H/J/K/L
local richtungen = {
    { "left",  "H" }, { "down", "J" }, { "up", "K" }, { "right", "L" },
}
for _, r in ipairs(richtungen) do
    local dir, vim = r[1], r[2]
    for _, k in ipairs({ dir, vim }) do
        hl.bind(mod .. " + " .. k,         hl.dsp.focus({ direction = dir }))
        hl.bind(mod .. " + SHIFT + " .. k, hl.dsp.window.move({ direction = dir }))
    end
end

hl.bind(mod .. " + CTRL + Return", hl.dsp.layout("swapwithmaster master"))  -- nach rechts groß holen
hl.bind(mod .. " + period",        hl.dsp.layout("cyclenext"))              -- nächstes Fenster

-- Größe: Breite H/L bzw. ←/→, Höhe K/J bzw. ↑/↓
local groessen = {
    { "left",  "H", -40, 0 }, { "right", "L", 40, 0 },
    { "up",    "K", 0, -40 }, { "down",  "J", 0, 40 },
}
for _, g in ipairs(groessen) do
    for _, k in ipairs({ g[1], g[2] }) do
        hl.bind(mod .. " + CTRL + " .. k, hl.dsp.window.resize({ x = g[3], y = g[4], relative = true }), { repeating = true })
    end
end

-- Layout
local function layout_setzen(name)
    return function ()
        local ws = hl.get_active_workspace()
        if ws then hl.workspace_rule({ workspace = tostring(ws.id), layout = name }) end
    end
end
hl.bind(mod .. " + U", hl.dsp.layout("addmaster"))        -- mehr im großen Bereich (Meta+I = IntelliJ)
hl.bind(mod .. " + D", hl.dsp.layout("removemaster"))     -- weniger im großen Bereich
hl.bind(mod .. " + R", hl.dsp.layout("orientationnext"))  -- Layout drehen
hl.bind(mod .. " + T", layout_setzen("master"))           -- Tile
hl.bind(mod .. " + M", layout_setzen("monocle"))          -- Monocle
hl.bind(mod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + CTRL + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
-- Bildmodi (Werte oben bei MONITORE)
hl.bind(mod .. " + F9",  function () bildmodus(bildmodi.lesen)  end)
hl.bind(mod .. " + F10", function () bildmodus(bildmodi.video)  end)
hl.bind(mod .. " + F11", function () bildmodus(bildmodi.gaming) end)
hl.bind(mod .. " + F12", naechste_stufe)                  -- Tag -> Grau -> Nacht
-- Alle Fenster der Arbeitsfläche floaten (bzw. alle zurück, wenn schon alle floaten)
hl.bind(mod .. " + SHIFT + F", function ()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local fenster = hl.get_workspace_windows(ws.id)
    local alle = true
    for _, w in ipairs(fenster) do if not w.floating then alle = false end end
    local aktion = alle and "unset" or "set"
    for _, w in ipairs(fenster) do
        hl.dispatch(hl.dsp.window.float({ action = aktion, window = "address:" .. w.address }))
    end
end)

-- Maus: Meta+Links ziehen = verschieben/tauschen, Meta+Rechts = Größe
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Screenshot/Aufnahme (Spectacle läuft unter Hyprland nicht): grim/slurp/wf-recorder
-- Screenshots → Zwischenablage + ~/Bilder/Screenshots, Aufnahmen → ~/Videos/Aufnahmen
hl.bind("Print",                         hl.dsp.exec_cmd(bin .. "saos-shot"))       -- Bereich
hl.bind("SHIFT + Print",                 hl.dsp.exec_cmd(bin .. "saos-shot voll"))  -- ganzer Bildschirm
hl.bind(mod .. " + Print",               hl.dsp.exec_cmd(bin .. "saos-rec"))        -- Bereich aufnehmen an/aus
hl.bind(mod .. " + SHIFT + Print",       hl.dsp.exec_cmd(bin .. "saos-rec voll"))   -- Bildschirm aufnehmen an/aus
hl.bind(mod .. " + SHIFT + R",           hl.dsp.exec_cmd(bin .. "saos-rec"))        -- Bereich aufnehmen an/aus
hl.bind(mod .. " + ALT + R",             hl.dsp.exec_cmd(bin .. "saos-rec voll"))   -- Bildschirm aufnehmen an/aus
hl.bind("CTRL + Print",                  hl.dsp.exec_cmd('grim -g "$(slurp -b 0b0b0d99 -c a05aff -w 1)" - | wl-copy'))  -- schneller Bereich → Zwischenablage

hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl s 5%+"),                            { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"),                            { locked = true, repeating = true })
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
-- Medientasten (auch Kopfhörer HD 350BT über AVRCP) → MPRIS des zuletzt aktiven Players, z. B. die YT-Kachel in Brave
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                           { locked = true })
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl pause"),                                { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                 { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                             { locked = true })
hl.bind("XF86AudioStop",         hl.dsp.exec_cmd("playerctl stop"),                                 { locked = true })

-------------------
-- FENSTERREGELN --
-------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Docker-Übersicht: zentriertes Float
hl.window_rule({
    name  = "saos-dock",
    match = { class = "^kitty$", title = "^DOCK$" },
    float  = true,
    center = true,
    size   = { 960, 480 },
})

-- Öffnen/Speichern-Dialog aller Apps (saos-files --portal): zentriertes Float
hl.window_rule({
    name  = "saos-files-dialog",
    match = { class = "^saos-files-dialog$" },
    float  = true,
    center = true,
    size   = { 1100, 700 },
})

-- Todos (todo.py, Meta+ß): zentriertes Float
hl.window_rule({
    name  = "saos-todo",
    match = { class = "^saos-todo$" },
    float  = true,
    center = true,
    size   = { 900, 700 },
})

-- update.logs-Kacheln (saos-logs, Meta+X sec / Meta+C tec): zentriertes Float
hl.window_rule({
    name  = "saos-logs",
    match = { class = "^saos-(sec|tec)$" },
    float  = true,
    center = true,
    size   = { 1280, 760 },
})

-- Leisten-Kacheln NET/BAT (saos-tile): oben rechts unter der Leiste, auf jeder Arbeitsfläche
hl.window_rule({
    name  = "saos-tile",
    match = { class = "^saos-tile$" },
    float = true,
    pin   = true,
    size  = { 520, 480 },
    move  = "monitor_w-window_w 28",
})
hl.window_rule({
    name  = "saos-tile-vol",
    match = { class = "^saos-tile$", title = "^VOL$" },
    size  = { 520, 300 },
})
-- Auswahlkachel SYSTEM (Meta+#): kompakt; beim Öffnen eines Eintrags setzt saos-sammel-tile
-- die Größe selbst auf die der alten Kachel und danach zurück
hl.window_rule({
    name  = "saos-tile-system",
    match = { class = "^saos-tile$", title = "^SYSTEM$" },
    size  = { 420, 330 },
})
-- DATA (Downloads/Übertragungen, über Meta+# oder `saos-tile data`): breiter für Dateinamen/Raten
hl.window_rule({
    name  = "saos-tile-data",
    match = { class = "^saos-tile$", title = "^DATA$" },
    size  = { 620, 560 },
})
-- Spickzettel KEYS (Meta+´): Auswahl kompakt, saos-keys-tile vergrößert für den Zettel selbst
hl.window_rule({
    name  = "saos-tile-keys",
    match = { class = "^saos-tile$", title = "^KEYS$" },
    size  = { 420, 320 },
})
hl.window_rule({
    name  = "saos-tile-sk3",
    match = { class = "^saos-tile$", title = "^SK3$" },
    size  = { 520, 200 },
})
-- SANDBOX (Meta+V): LLM-Sandbox live – Container, Modell-Tempo, Aufgabe, Agent-Protokoll; ohne Scrollen
hl.window_rule({
    name  = "saos-tile-sandbox",
    match = { class = "^saos-tile$", title = "^SANDBOX$" },
    size  = { 760, 620 },
})
-- META-V (Meta+V): Tabs SANDBOX/WORKFLOWS/AGENTS; 2 Zeilen Tab-Leiste mehr als SANDBOX
hl.window_rule({
    name  = "saos-tile-meta-v",
    match = { class = "^saos-tile$", title = "^META-V$" },
    size  = { 780, 680 },
})

-- Nachricht von `timer -m` (saos-timer-tile): eigene Klasse, damit saos-tile sie nicht mit schließt
hl.window_rule({
    name  = "saos-timer-tile",
    match = { class = "^saos-timer-tile$" },
    float = true,
    pin   = true,
    size  = { 520, 240 },
    move  = "monitor_w-window_w 28",
})

-- Eingabezeile (saos-timer): kleines Float in der Mitte
hl.window_rule({
    name  = "saos-eingabe",
    match = { class = "^saos-eingabe$" },
    float  = true,
    center = true,
    size   = { 640, 90 },
})

-- Timer-Blitz (pinkflash) ist seit F45 Blitz.qml in der Quickshell, braucht keine Fensterregel

-- agent-tile (Super+A) und local-tile (Meta+Q): Quellen in ~/dev; fehlt ein Repo, läuft der Rest weiter
local function laden(pfad)
    local f = io.open(pfad)
    if not f then return end
    f:close()
    local okay, fehler = pcall(dofile, pfad)
    if not okay then hl.exec_cmd("notify-send 'hyprland.lua' " .. string.format("%q", tostring(fehler))) end
end
laden(os.getenv("HOME") .. "/dev/agent-tile/hypr/agents.lua")
laden(os.getenv("HOME") .. "/dev/local-tile/hypr/local.lua")  -- nach agents.lua
-- agents.lua schaltet Blur global ein; SAOS: kein Blur (Handoff 02b)
hl.config({ decoration = { blur = { enabled = false } } })
