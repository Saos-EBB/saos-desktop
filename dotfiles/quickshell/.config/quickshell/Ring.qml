import Quickshell
import Quickshell.Wayland
import QtQuick

// Ring über alle Kacheln (Meta+Shift+Space, `qs ipc call ring toggle`).
// Nachbau von saos-ring (GTK) ohne Extra-Pakete. Mausrad/Pfeile/J,K/Tab drehen,
// Enter/Space/Klick öffnet, Ziffer öffnet direkt, Esc/Rechtsklick/Klick daneben schließt.
PanelWindow {
    id: ring
    property bool offen: false
    property int wahl: 0
    property real rad: 0
    visible: offen

    readonly property var kacheln: [
        { id: "net",    name: "NET",    info: "Netzwerk" },
        { id: "bat",    name: "BAT",    info: "Akku" },
        { id: "vol",    name: "VOL",    info: "Lautstärke" },
        { id: "bt",     name: "BT",     info: "Bluetooth" },
        { id: "sk3",    name: "SK3",    info: "Skate 3" },
        { id: "ports",  name: "PORTS",  info: "Offene Ports" },
        { id: "kbd",    name: "KBD",    info: "Tastaturfarbe" },
        { id: "sys",    name: "SYS",    info: "Systemmonitor" },
        { id: "docker", name: "PODMAN", info: "Container" },
    ]
    readonly property int n: kacheln.length
    readonly property var aktuell: kacheln[((wahl % n) + n) % n]

    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0.043, 0.043, 0.051, 0.55)   // bg #0b0b0d, 55 %
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "saos-ring"
    WlrLayershell.keyboardFocus: offen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function umschalten() { offen = !offen; wahl = 0; rad = 0 }
    function oeffnen(kachel) { offen = false; Status.kachel(kachel.id) }

    // Klick daneben / Rechtsklick schließt, Rad dreht überall
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) { ring.offen = false; return }
            const p = mapToItem(rahmen, m.x, m.y)
            if (p.x < 0 || p.y < 0 || p.x > rahmen.width || p.y > rahmen.height) ring.offen = false
        }
        onWheel: w => {
            ring.rad += w.angleDelta.y !== 0 ? -w.angleDelta.y / 120 : -w.angleDelta.x / 120
            while (Math.abs(ring.rad) >= 1) {   // Touchpad: ein Schritt je ganze Raste
                const s = ring.rad > 0 ? 1 : -1
                ring.wahl += s
                ring.rad -= s
            }
        }
    }

    Rectangle {
        id: rahmen
        width: 640; height: 640
        anchors.centerIn: parent
        color: Farben.bg
        border.width: 2
        border.color: Farben.akzent
        focus: ring.offen

        Keys.onPressed: e => {
            const k = e.key
            if (k === Qt.Key_Escape) ring.offen = false
            else if ([Qt.Key_Right, Qt.Key_Down, Qt.Key_J, Qt.Key_L, Qt.Key_Tab].includes(k)) ring.wahl++
            else if ([Qt.Key_Left, Qt.Key_Up, Qt.Key_K, Qt.Key_H, Qt.Key_Backtab].includes(k)) ring.wahl--
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(k)) ring.oeffnen(ring.aktuell)
            else if (k >= Qt.Key_1 && k < Qt.Key_1 + ring.n) ring.oeffnen(ring.kacheln[k - Qt.Key_1])
            else return
            e.accepted = true
        }

        Text {
            x: 20; y: 14
            text: "KACHELN"
            color: Farben.text
            font.family: Farben.schrift; font.pixelSize: 13; font.bold: true
        }
        Rectangle { y: 46; width: parent.width; height: 1; color: Farben.akzent }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            text: "Rad/Pfeile drehen · Enter öffnen · 1-" + ring.n + " direkt · Esc zu"
            color: Farben.akzent
            font.family: Farben.schrift; font.pixelSize: 13
        }

        Item {
            id: mitte
            x: parent.width / 2
            y: 46 + (parent.height - 46 - 44) / 2
            readonly property real radius: 200

            Rectangle {
                width: mitte.radius * 2; height: width; radius: width / 2
                x: -mitte.radius; y: -mitte.radius
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(0.302, 0.553, 1, 0.35)   // akzent, 35 %
            }

            Repeater {
                model: ring.kacheln
                delegate: Rectangle {
                    id: punkt
                    required property var modelData
                    required property int index
                    readonly property bool gewaehlt: index === ((ring.wahl % ring.n) + ring.n) % ring.n
                    // die Gewählte steht oben
                    readonly property real w: (index - ring.wahl) / ring.n * 2 * Math.PI - Math.PI / 2
                    readonly property real r: gewaehlt ? 50 : 40
                    x: mitte.radius * Math.cos(w) - r
                    y: mitte.radius * Math.sin(w) - r
                    width: r * 2; height: r * 2; radius: r
                    color: gewaehlt ? Farben.akzent : Farben.bg
                    border.width: 1.5
                    border.color: Farben.akzent

                    Text {
                        anchors.centerIn: parent
                        text: punkt.modelData.name
                        color: punkt.gewaehlt ? Farben.bg : Farben.text
                        font.family: Farben.schrift; font.bold: true
                        font.pixelSize: punkt.gewaehlt ? 15 : 13
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 6 }
                        text: punkt.index + 1
                        color: punkt.gewaehlt ? Farben.bg : Farben.akzent
                        font.family: Farben.schrift; font.pixelSize: 11
                    }
                    MouseArea { anchors.fill: parent; onClicked: ring.oeffnen(punkt.modelData) }
                }
            }

            Text {
                anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -12 }
                text: ring.aktuell.name
                color: Farben.text
                font.family: Farben.schrift; font.pixelSize: 22; font.bold: true
            }
            Text {
                anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 18 }
                text: ring.aktuell.info
                color: Farben.gedimmt
                font.family: Farben.schrift; font.pixelSize: 13
            }
        }
    }
}
