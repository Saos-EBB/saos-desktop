import Quickshell
import Quickshell.Io
import QtQuick

// SAOS-Shell (Quickshell 0.2): Leiste je Monitor, Benachrichtigungen, Sammelkachel, Ring.
// Start: `qs` (hyprland.lua). Steuerung: `qs ipc call sammel toggle` (Meta+#), `qs ipc call ring toggle` (Meta+Shift+Space).
ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Leiste {
            onSammel: sammel.umschalten()
        }
    }

    Meldungen {}

    Sammelkachel { id: sammel }

    Ring { id: ring }

    Uhr { id: uhr }

    IpcHandler {
        target: "uhr"
        function an(schrift: string): void { uhr.schrift = schrift; uhr.an = true }
        function aus(): void { uhr.an = false }
    }

    IpcHandler {
        target: "ring"
        function toggle(): void { ring.umschalten() }
    }

    IpcHandler {
        target: "sammel"
        function toggle(): void { sammel.umschalten() }
        function zu(): void { sammel.offen = false }
    }
}
