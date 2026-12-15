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
    readonly property color akzent:   "#a05aff"   // Einzelakzent lila (Mitte des Verlaufs; vorher blau 4d8dff)
    readonly property color akzent2:  "#ff5fa2"
    readonly property color neon:     "#39ff14"   // laufender Timer in der Leiste, soll rausstechen
    // SAOS-Verlauf rot -> pink -> lila -> blau (wie Kacheln, Fensterrand, kb-rgb saos)
    readonly property var verlauf: ["#ff3c50", "#ff5fa2", "#a05aff", "#4d8dff"]

    function verlaufFarbe(t) {
        const n = verlauf.length - 1
        t = Math.max(0, Math.min(1, t)) * n
        const i = Math.min(Math.floor(t), n - 1), f = t - i
        const a = Qt.color(verlauf[i]), b = Qt.color(verlauf[i + 1])
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1)
    }
    function hex2(x) { return ("0" + Math.round(x * 255).toString(16)).slice(-2) }
    // Text als RichText, jedes Zeichen eigene Farbe
    function verlaufHtml(s) {
        s = String(s)
        const z = Array.from(s), n = Math.max(1, z.length - 1)
        let out = ""
        for (let i = 0; i < z.length; i++) {
            const c = verlaufFarbe(i / n)
            const ch = z[i] === "<" ? "&lt;" : z[i] === ">" ? "&gt;" : z[i] === "&" ? "&amp;" : z[i]
            out += '<font color="#' + hex2(c.r) + hex2(c.g) + hex2(c.b) + '">' + ch + "</font>"
        }
        return out
    }
    readonly property string schrift: "JetBrains Mono"
    readonly property string leistenSchrift: "Mexican Pride"   // ganze Leiste (Saos 13.12.2026)
    readonly property int groesse:    11
    readonly property int leiste:     28   // Höhe der Leiste; Kachel-Regeln in hyprland.lua rechnen damit
}
