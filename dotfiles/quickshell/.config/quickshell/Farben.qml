pragma Singleton
import Quickshell
import QtQuick

// Tokens aus HANDOFF-fedora45-setup.md, Phase 02b. Ecken 0, keine Schatten, kein Blur.
Singleton {
    readonly property color bg:       "#0b0b0d"
    readonly property color flaeche:  "#141418"
    readonly property color linie:    "#2a2a30"
    readonly property color text:     "#e6e6ea"
    readonly property color gedimmt:  "#8a8a94"
    readonly property color akzent:   "#4d8dff"
    readonly property color akzent2:  "#ff5fa2"
    readonly property color neon:     "#39ff14"   // laufender Timer in der Leiste, soll rausstechen
    readonly property string schrift: "JetBrains Mono"
    readonly property string leistenSchrift: "Mexican Pride"   // ganze Leiste (Saos 13.12.2026)
    readonly property int groesse:    11
    readonly property int leiste:     28   // Höhe der Leiste; Kachel-Regeln in hyprland.lua rechnen damit
}
