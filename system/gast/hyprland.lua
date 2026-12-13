-- SAOS – Hyprland für den Gast (Phase 04). Gehört root, unveränderbar (chattr +i).
-- Nur Brave im Vollbild, Lautstärke, Medientasten und Abmelden (Meta+Shift+Esc → SDDM).
-- Kein Terminal, kein Launcher, keine Arbeitsflächen-Tasten.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.config({
    general = {
        gaps_in = 0, gaps_out = 0, border_size = 0,
        layout = "master",
    },
    decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
    animations = { enabled = false },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(0b0b0d)",
    },
    input = {
        kb_layout = "de",
        touchpad  = { natural_scroll = true },
    },
})

hl.on("hyprland.start", function ()
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    -- Brave im Vollbild; wird es geschlossen, startet es nach 1 s neu
    hl.exec_cmd("sh -c 'while true; do brave-browser --start-fullscreen; sleep 1; done'")
end)
hl.on("hyprland.shutdown", function ()
    hl.exec_cmd("systemctl --user stop hyprland-session.target")
end)

-- Lautstärke + Medientasten
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl pause"),      { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioStop",        hl.dsp.exec_cmd("playerctl stop"),       { locked = true })

-- Abmelden: Hyprland beenden → zurück zu SDDM
hl.bind("SUPER + SHIFT + Escape", hl.dsp.exit())
