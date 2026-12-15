import Quickshell
import Quickshell.Hyprland
import QtQuick

// Leiste oben, eine je Monitor. Nur Text, keine Icons. Schrift Mexican Pride im SAOS-Verlauf, Timer neongrün.
// Links: Arbeitsflächen · Mitte: Uhr · Rechts: TIMER VOL BT NET BAT
// Klick auf VOL/BT/NET/BAT = Einzelkachel, Rechtsklick = Auswahlkachel SYSTEM (auch Meta+#).
PanelWindow {
    id: leiste
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Farben.leiste
    color: Farben.bg

    signal sammel()

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width; height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0;  color: Farben.verlauf[0] }
            GradientStop { position: 0.33; color: Farben.verlauf[1] }
            GradientStop { position: 0.66; color: Farben.verlauf[2] }
            GradientStop { position: 1.0;  color: Farben.verlauf[3] }
        }
    }

    // --- Arbeitsflächen dieses Monitors (ohne Special-Workspaces)
    Row {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        Repeater {
            model: Hyprland.workspaces
            delegate: Etikett {
                required property var modelData
                visible: modelData.id > 0 && modelData.monitor?.name === leiste.screen?.name
                height: parent.height
                text: modelData.name
                gewaehlt: modelData.active
                // activate() schickt "workspace N" – das versteht die Lua-Config (hyprland.lua) nicht mehr
                onLinks: Hyprland.dispatch("hl.dsp.focus({workspace = " + modelData.id + "})")
            }
        }
    }

    // --- Uhr
    SystemClock { id: uhr; precision: SystemClock.Minutes }
    Text {
        anchors.centerIn: parent
        textFormat: Text.RichText
        text: Farben.verlaufHtml(Qt.formatDateTime(uhr.date, "HH:mm"))
        // fest "Mexican Pride" wie im alten System (Saos 05.12.2026: in der Leiste keine wechselnden Schriften)
        font.family: Farben.leistenSchrift
        font.pixelSize: 22
    }

    // --- Status rechts
    Row {
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }

        Etikett {
            height: parent.height
            visible: Status.timer !== ""
            text: Status.timer
            hervor: true
            hervorFarbe: Farben.neon
            onLinks: Status.starte([Quickshell.env("HOME") + "/.local/bin/saos-timer"])
        }
        Etikett {
            height: parent.height
            text: Status.stumm ? "VOL —" : "VOL " + Math.round(Status.lautstaerke * 100)
            onLinks: Status.kachel("vol")
            onRechts: leiste.sammel()
        }
        Etikett {
            height: parent.height
            text: !Status.btAn ? "BT —"
                : Status.btVerbunden.length ? "BT " + Status.btVerbunden[0].name
                : "BT"
            onLinks: Status.kachel("bt")
            onRechts: leiste.sammel()
        }
        Etikett {
            height: parent.height
            text: !Status.wlanAn ? "NET —"
                : Status.netzAktiv ? "NET " + Status.netzAktiv.name
                : "NET ?"
            onLinks: Status.kachel("net")
            onRechts: leiste.sammel()
        }
        Etikett {
            height: parent.height
            visible: Status.hatAkku
            text: "BAT " + Status.akkuLeiste + (Status.laedt ? "+" : "")   // relativ zur Ladegrenze
            hervor: !Status.laedt && Status.akkuProzent <= 20   // Warnung: hell (text), fällt neben dem Verlauf auf
            onLinks: Status.kachel("bat")
            onRechts: leiste.sammel()
        }
    }
}
