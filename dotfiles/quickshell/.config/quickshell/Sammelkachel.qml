import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick

// Sammelkachel NET + BT + VOL + BAT (Meta+V oder Rechtsklick auf die Leiste).
// Oben rechts unter der Leiste, Esc oder Meta+V schließt. Feinheiten bleiben in den
// Einzelkacheln (Kopf-Klick öffnet sie): WLAN-Passwort, Koppeln, Bass-Boost-Details.
PanelWindow {
    id: k
    property bool offen: false
    visible: offen

    anchors { top: true; right: true }
    margins.top: Farben.leiste
    implicitWidth: 460
    implicitHeight: inhalt.implicitHeight + 2
    color: Farben.bg
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: offen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    function umschalten() { offen = !offen; if (offen) Status.leseHelligkeit() }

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
    component Trenner: Rectangle { width: inhalt.width; height: 1; color: Farben.linie }

    Column {
        id: inhalt
        x: 16; y: 12
        width: k.implicitWidth - 32
        spacing: 6
        focus: k.offen
        Keys.onEscapePressed: k.offen = false
        bottomPadding: 12

        // ---------- VOL
        Row {
            spacing: 12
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
        Trenner {}

        // ---------- BT
        Row {
            spacing: 12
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
        Trenner {}

        // ---------- NET
        Row {
            spacing: 12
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
        Trenner {}

        // ---------- BAT
        Row {
            spacing: 12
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
