import Quickshell
import Quickshell.Io
import QtQuick

// SAOS-Shell (Quickshell 0.2): Leiste je Monitor, Benachrichtigungen, Ring, Hintergrund-Uhr.
// Start: `qs` (hyprland.lua). Steuerung: `qs ipc call ring toggle` (Meta+Shift+Space).
ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Leiste {
            onSammel: Status.kachel("sammel")
        }
    }

    Meldungen {}

    Ring { id: ring }

    Uhr { id: uhr }

    IpcHandler {
        target: "uhr"
        function an(schrift: string): void { uhr.schrift = schrift; uhr.an = true }
        function aus(): void { uhr.an = false }
    }

    Blitz { id: blitz }

    IpcHandler {
        target: "blitz"
        function zeigen(farbe: string, ms: int): void { blitz.zeigen(farbe, ms) }
    }

    IpcHandler {
        target: "ring"
        function toggle(): void { ring.umschalten() }
    }
}
