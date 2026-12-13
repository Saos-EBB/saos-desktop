import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick

// Sammelkachel (Meta+#, Rechtsklick auf die Leiste): listet die System-Kacheln NET BT VOL BAT
// als Knöpfe. Knopf (Klick, Enter, 1–4) ersetzt die Liste durch die gewählte Kachel.
// Esc: zurück zur Liste, in der Liste schließt Esc. Kopf-Klick öffnet die volle kitty-Kachel.
PanelWindow {
    id: k
    property bool offen: false
    property string ansicht: ""          // "" = Liste, sonst net|bt|vol|bat
    property int markiert: 0
    visible: offen

    anchors { top: true; right: true }
    margins.top: Farben.leiste
    implicitWidth: 460
    implicitHeight: inhalt.y + inhalt.implicitHeight + 1
    color: Farben.bg
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: offen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property var kacheln: [
        { id: "net", name: "NET", info: () => !Status.wlanAn ? "aus" : Status.netzAktiv ? Status.netzAktiv.name : "nicht verbunden" },
        { id: "bt",  name: "BT",  info: () => !Status.btAn ? "aus" : Status.btVerbunden.length ? Status.btVerbunden.map(d => d.name).join(", ") : "an" },
        { id: "vol", name: "VOL", info: () => (Status.stumm ? "stumm" : Math.round(Status.lautstaerke * 100) + " %") + "  " + Status.senkenName(Status.senke) },
        { id: "bat", name: "BAT", info: () => Status.akkuProzent + " %" + (Status.laedt ? " lädt" : "") },
    ]

    function umschalten() {
        offen = !offen
        ansicht = ""
        markiert = 0
        if (offen) Status.leseHelligkeit()
    }
    function waehle(id) { ansicht = id; if (id === "bat") Status.leseHelligkeit() }

    Rectangle { anchors.fill: parent; color: "transparent"; border.width: 1; border.color: Farben.akzent }

    component Kopf: Etikett {
        property string kachel
        leftPadding: 0
        font.bold: true
        color: Farben.akzent
        onLinks: { Status.kachel(kachel); k.offen = false }
    }
    component Zeile: Etikett {
        leftPadding: 0
        width: inhalt.width
        elide: Text.ElideRight
        font.pixelSize: Farben.groesse + 1
    }
    component Zurueck: Etikett {
        leftPadding: 0
        text: "<"
        onLinks: k.ansicht = ""
    }

    Column {
        id: inhalt
        x: 16; y: 12
        width: k.implicitWidth - 32
        spacing: 6
        focus: k.offen
        bottomPadding: 12

        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { if (k.ansicht) k.ansicht = ""; else k.offen = false }
            else if (k.ansicht) return
            else if (e.key === Qt.Key_Down || e.key === Qt.Key_J || e.key === Qt.Key_Tab) k.markiert = (k.markiert + 1) % k.kacheln.length
            else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) k.markiert = (k.markiert + k.kacheln.length - 1) % k.kacheln.length
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) k.waehle(k.kacheln[k.markiert].id)
            else if (e.key >= Qt.Key_1 && e.key < Qt.Key_1 + k.kacheln.length) k.waehle(k.kacheln[e.key - Qt.Key_1].id)
            else return
            e.accepted = true
        }

        // ---------- Liste: ein Knopf je Kachel
        Repeater {
            model: k.ansicht === "" ? k.kacheln : []
            delegate: Rectangle {
                id: knopf
                required property var modelData
                required property int index
                readonly property bool aktiv: k.markiert === index || maus.containsMouse
                width: inhalt.width
                height: 44
                color: aktiv ? Farben.flaeche : Farben.bg
                border.width: 1
                border.color: aktiv ? Farben.akzent : Farben.linie

                Text {
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    text: (knopf.index + 1) + "  " + knopf.modelData.name
                    color: knopf.aktiv ? Farben.akzent : Farben.text
                    font.family: Farben.schrift; font.pixelSize: Farben.groesse + 2; font.bold: true
                }
                Text {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: parent.width - 120
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: knopf.modelData.info()
                    color: Farben.gedimmt
                    font.family: Farben.schrift; font.pixelSize: Farben.groesse + 1
                }
                MouseArea {
                    id: maus
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: k.markiert = knopf.index
                    onClicked: k.waehle(knopf.modelData.id)
                }
            }
        }

        // ---------- NET
        Column {
            visible: k.ansicht === "net"
            width: inhalt.width
            spacing: 6
            Row {
                spacing: 12
                Zurueck {}
                Kopf { text: "NET"; kachel: "net" }
                Etikett {
                    text: Status.wlanAn ? "wlan an" : "wlan aus"
                    hervor: Status.wlanAn
                    onLinks: Networking.wifiEnabled = !Networking.wifiEnabled
                }
            }
            Repeater {
                // bekannte Netze und die 6 stärksten; unbekannte mit Passwort → NET-Kachel
                model: Status.wlanAn ? Status.netze.filter((n, i) => n.known || n.connected || i < 6) : []
                delegate: Zeile {
                    required property var modelData
                    text: (modelData.connected ? "> " : "  ") + modelData.name
                          + "  " + Math.round(modelData.signalStrength * 100) + "%"
                          + (modelData.known ? "" : modelData.security === WifiSecurityType.Open ? "  offen" : "  *")
                    hervor: modelData.connected
                    onLinks: {
                        if (modelData.connected) modelData.disconnect()
                        else if (modelData.known || modelData.security === WifiSecurityType.Open) modelData.connect()
                        else { Status.kachel("net"); k.offen = false }
                    }
                }
            }
        }

        // ---------- BT
        Column {
            visible: k.ansicht === "bt"
            width: inhalt.width
            spacing: 6
            Row {
                spacing: 12
                Zurueck {}
                Kopf { text: "BT"; kachel: "bt" }
                Etikett {
                    text: Status.btAn ? "an" : "aus"
                    hervor: Status.btAn
                    onLinks: if (Status.adapter) Status.adapter.enabled = !Status.adapter.enabled
                }
            }
            Repeater {
                model: Status.btAn ? Status.btGeraete : []
                delegate: Zeile {
                    required property var modelData
                    text: (modelData.connected ? "> " : "  ") + modelData.name
                          + (modelData.batteryAvailable ? "  " + Math.round(modelData.battery * 100) + " %" : "")
                          + (modelData.state === BluetoothDeviceState.Connecting ? "  …" : "")
                    hervor: modelData.connected
                    onLinks: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }
        }

        // ---------- VOL
        Column {
            visible: k.ansicht === "vol"
            width: inhalt.width
            spacing: 6
            Row {
                spacing: 12
                Zurueck {}
                Kopf { text: "VOL"; kachel: "vol" }
                Etikett {
                    text: Status.stumm ? "stumm" : Math.round(Status.lautstaerke * 100) + " %"
                    hervor: Status.stumm; hervorFarbe: Farben.akzent2
                    onLinks: Status.umschaltenStumm()
                }
                Etikett {
                    text: "bass"
                    onLinks: Status.starte([Quickshell.env("HOME") + "/.local/bin/saos-bassboost"])
                }
            }
            Regler {
                width: inhalt.width
                max: 1.5
                grenze: 1
                wert: Status.lautstaerke
                onGesetzt: v => Status.setzeLautstaerke(v)
            }
            Repeater {
                model: Status.senken
                delegate: Zeile {
                    required property var modelData
                    text: (modelData === Status.senke ? "> " : "  ") + Status.senkenName(modelData)
                    hervor: modelData === Status.senke
                    onLinks: Status.nimmSenke(modelData)
                }
            }
        }

        // ---------- BAT
        Column {
            visible: k.ansicht === "bat"
            width: inhalt.width
            spacing: 6
            Row {
                spacing: 12
                Zurueck {}
                Kopf { text: "BAT"; kachel: "bat" }
                Etikett {
                    visible: Status.hatAkku
                    text: Status.akkuProzent + " %" + (Status.laedt ? " lädt" : "")
                          + (Status.laedt ? (Status.akku.timeToFull > 0 ? "  voll in " + Status.dauer(Status.akku.timeToFull) : "")
                                           : (Status.akku.timeToEmpty > 0 ? "  noch " + Status.dauer(Status.akku.timeToEmpty) : ""))
                    hervor: !Status.laedt && Status.akkuProzent <= 20
                    hervorFarbe: Farben.akzent2
                }
            }
            Row {
                Repeater {
                    model: [
                        { name: "spar",     p: PowerProfile.PowerSaver },
                        { name: "balance",  p: PowerProfile.Balanced },
                        { name: "leistung", p: PowerProfile.Performance },
                    ]
                    delegate: Etikett {
                        required property var modelData
                        leftPadding: 0; rightPadding: 16
                        visible: modelData.p !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                        text: modelData.name
                        hervor: PowerProfiles.profile === modelData.p
                        onLinks: PowerProfiles.profile = modelData.p
                    }
                }
            }
            Row {
                spacing: 12
                Text {
                    text: "hell " + (Status.helligkeit < 0 ? "?" : Status.helligkeit)
                    width: 80
                    color: Farben.gedimmt
                    font.family: Farben.schrift
                    font.pixelSize: Farben.groesse + 1
                }
                Regler {
                    width: inhalt.width - 92
                    anchors.verticalCenter: parent.verticalCenter
                    max: 100
                    wert: Math.max(0, Status.helligkeit)
                    onGesetzt: v => Status.setzeHelligkeit(v)
                }
            }
        }
    }
}
