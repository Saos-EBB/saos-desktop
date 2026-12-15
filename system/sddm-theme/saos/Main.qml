import QtQuick
import SddmComponents 2.0

// SAOS – SDDM-Theme. Nur Raster und Passwortfeld (zuletzt benutzter User),
// unten rechts ein kleines unbeschriftetes Gast-Symbol (meldet "gast" ohne Passwort an).
// Keine Uhr, kein Hostname, keine Session-Auswahl: Session ist immer Hyprland,
// welche Config gilt, entscheidet das Home des Users.
Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#0b0b0d"

    readonly property color linie:  "#2a2a30"
    readonly property color akzent: "#a05aff"   // Einzelakzent lila (Mitte des Verlaufs)
    // SAOS-Verlauf rot -> pink -> lila -> blau, wie Desktop-Raster, Fensterrand und Leiste
    readonly property var verlauf: ["#ff3c50", "#ff5fa2", "#a05aff", "#4d8dff"]
    function verlaufFarbe(t) {
        const n = verlauf.length - 1
        t = Math.max(0, Math.min(1, t)) * n
        const i = Math.min(Math.floor(t), n - 1), f = t - i
        const a = Qt.color(verlauf[i]), b = Qt.color(verlauf[i + 1])
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1)
    }
    readonly property color text:   "#e6e6ea"
    readonly property string gast: config.gast || "gast"

    // --- Benutzer: zuletzt angemeldeter, aber nie der Gast; Gast-Symbol nur, wenn es das Konto gibt
    property string hauptUser: ""
    property bool gastDa: false
    Repeater {
        model: userModel
        delegate: Item {
            required property string name
            Component.onCompleted: {
                if (name === root.gast) root.gastDa = true
                else if (root.hauptUser === "" || name === userModel.lastUser) root.hauptUser = name
            }
        }
    }

    // --- Session: immer Hyprland (nicht die uwsm-Variante)
    property int hyprland: sessionModel.lastIndex
    Repeater {
        model: sessionModel
        delegate: Item {
            required property int index
            required property string file
            Component.onCompleted: if (/(^|\/)hyprland\.desktop$/.test(file)) root.hyprland = index
        }
    }

    // --- Raster 48 px, wie saos-bg: Linien im Verlauf (links rot -> rechts blau), 45 % hell
    Item {
        anchors.fill: parent
        opacity: 0.45
        Repeater {
            model: Math.ceil(root.width / 48)
            Rectangle { x: index * 48; width: 1; height: root.height; color: root.verlaufFarbe(x / root.width) }
        }
        Repeater {
            model: Math.ceil(root.height / 48)
            Rectangle {
                y: index * 48; height: 1; width: root.width
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0;  color: root.verlauf[0] }
                    GradientStop { position: 0.33; color: root.verlauf[1] }
                    GradientStop { position: 0.66; color: root.verlauf[2] }
                    GradientStop { position: 1.0;  color: root.verlauf[3] }
                }
            }
        }
    }

    // --- Passwortfeld: eckig, ohne Text; falsches Passwort = Feld wird nur leer.
    //     Rand im Verlauf: Verlaufsfläche, darüber 1 px kleiner das schwarze Feld
    Rectangle {
        width: 322; height: 46
        anchors.centerIn: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0;  color: root.verlauf[0] }
            GradientStop { position: 0.33; color: root.verlauf[1] }
            GradientStop { position: 0.66; color: root.verlauf[2] }
            GradientStop { position: 1.0;  color: root.verlauf[3] }
        }
    }
    Rectangle {
        id: feld
        width: 320; height: 44
        anchors.centerIn: parent
        color: "#0b0b0d"

        TextInput {
            id: passwort
            anchors.fill: parent
            anchors.margins: 12
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            echoMode: TextInput.Password
            passwordCharacter: "•"
            color: root.text
            selectionColor: root.akzent
            font.family: "JetBrains Mono"
            font.pixelSize: 16
            focus: true
            clip: true
            onAccepted: if (root.hauptUser) sddm.login(root.hauptUser, text, root.hyprland)
            Keys.onEscapePressed: text = ""
        }
    }

    // --- Gast: kleines Symbol (Umriss eines Kopfes), keine Beschriftung
    Item {
        visible: root.gastDa
        width: 28; height: 28
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        opacity: gastMaus.containsMouse ? 1 : 0.5

        Rectangle {   // Kopf
            width: 10; height: 10; radius: 5
            anchors.horizontalCenter: parent.horizontalCenter
            y: 3
            color: "transparent"; border.width: 1; border.color: root.akzent
        }
        Rectangle {   // Schultern
            width: 20; height: 9
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16
            color: "transparent"; border.width: 1; border.color: root.akzent
        }
        MouseArea {
            id: gastMaus
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: sddm.login(root.gast, "", root.hyprland)
        }
    }

    Connections {
        target: sddm
        function onLoginFailed() { passwort.text = ""; passwort.forceActiveFocus() }
    }
}
