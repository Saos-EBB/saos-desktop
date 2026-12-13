import Quickshell
import Quickshell.Io
import QtQuick

// SAOS-Shell (Quickshell 0.2): Leiste je Monitor, Benachrichtigungen, Sammelkachel.
// Start: `qs` (hyprland.lua). Steuerung: `qs ipc call sammel toggle` (Meta+V).
ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Leiste {
            onSammel: sammel.umschalten()
        }
    }

    Meldungen {}

    Sammelkachel { id: sammel }

    IpcHandler {
        target: "sammel"
        function toggle(): void { sammel.umschalten() }
        function zu(): void { sammel.offen = false }
    }
}
