import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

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

            // Uhrzeit als Maske, darunter ein senkrechter SAOS-Verlauf: unten rot -> oben blau
            Text {
                id: zeit
                anchors.centerIn: parent
                text: Qt.formatDateTime(takt.date, "HH:mm")
                color: "white"
                font.family: uhr.schrift
                font.pixelSize: Math.round(parent.height * 0.28)
                visible: false
                layer.enabled: true
            }
            Rectangle {
                id: farbe
                anchors.fill: zeit
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: Farben.verlauf[3] }   // oben blau
                    GradientStop { position: 0.33; color: Farben.verlauf[2] }
                    GradientStop { position: 0.66; color: Farben.verlauf[1] }
                    GradientStop { position: 1.0;  color: Farben.verlauf[0] }   // unten rot
                }
            }
            MultiEffect {
                anchors.fill: zeit
                source: farbe
                maskEnabled: true
                maskSource: zeit
            }
        }
    }
}
