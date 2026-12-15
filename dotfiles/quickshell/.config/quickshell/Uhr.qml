import Quickshell
import Quickshell.Wayland
import QtQuick

// Große Hintergrund-Uhr (saos-anim clock): Graffiti-Schrift, Hintergrund-Ebene, je Monitor.
// Schrift kommt von saos-anim (reihum bei jedem Start), Wechsel hart jede Minute.
// Steuerung: qs ipc call uhr an "<Schrift>" / qs ipc call uhr aus
Scope {
    id: uhr
    property bool an: false
    property string schrift: "JetBrains Mono"

    SystemClock { id: takt; precision: SystemClock.Minutes; enabled: uhr.an }

    Variants {
        model: uhr.an ? Quickshell.screens : []
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "saos-anim-uhr"
            mask: Region {}   // keine Klicks abfangen

            Text {
                anchors.centerIn: parent
                text: Qt.formatDateTime(takt.date, "HH:mm")
                color: "#4d8dff"   // feste Farbe, unabhängig vom Leisten-Akzent
                font.family: uhr.schrift
                font.pixelSize: Math.round(parent.height * 0.28)
            }
        }
    }
}
