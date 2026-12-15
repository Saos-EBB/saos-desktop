import Quickshell
import Quickshell.Wayland
import QtQuick

// Timer-Blitz (pinkflash): färbt alle Monitore kurz ein, oberste Ebene, keine Klicks, kein Fokus.
// Steuerung: qs ipc call blitz zeigen "<#farbe>" <millisekunden>
Scope {
    id: blitz
    property bool an: false
    property color farbe: Farben.akzent2

    function zeigen(f, ms) {
        farbe = f
        aus.interval = Math.max(50, ms)
        an = true
        aus.restart()
    }

    Timer { id: aus; onTriggered: blitz.an = false }

    Variants {
        model: blitz.an ? Quickshell.screens : []
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: blitz.farbe
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "saos-blitz"
            mask: Region {}   // Klicks gehen durch
        }
    }
}
