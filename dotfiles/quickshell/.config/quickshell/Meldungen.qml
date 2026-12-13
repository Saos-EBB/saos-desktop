import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Benachrichtigungen (ersetzt mako): oben rechts unter der Leiste, untereinander.
// Klick = schließen, Standard 5 s (oder was das Programm vorgibt).
Scope {
    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        actionsSupported: false
        imageSupported: false
        onNotification: n => n.tracked = true
    }

    PanelWindow {
        anchors { top: true; right: true }
        margins.top: Farben.leiste
        implicitWidth: 380
        implicitHeight: Math.max(1, spalte.implicitHeight)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        visible: server.trackedNotifications.values.length > 0
        // nur die Kästen nehmen Klicks an, der Rest geht durch
        mask: Region { item: spalte }

        Column {
            id: spalte
            width: parent.width
            Repeater {
                model: server.trackedNotifications
                delegate: Rectangle {
                    id: kasten
                    required property var modelData
                    width: spalte.width
                    height: inhalt.implicitHeight + 24
                    color: Farben.bg
                    border.width: 1
                    border.color: modelData.urgency === NotificationUrgency.Critical ? Farben.akzent2 : Farben.akzent

                    Column {
                        id: inhalt
                        x: 12; y: 12
                        width: parent.width - 24
                        spacing: 4
                        Text {
                            width: parent.width
                            text: kasten.modelData.summary
                            color: Farben.text
                            font.family: Farben.schrift
                            font.pixelSize: Farben.groesse + 1
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            visible: text !== ""
                            text: kasten.modelData.body
                            color: Farben.gedimmt
                            font.family: Farben.schrift
                            font.pixelSize: Farben.groesse
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                    }

                    MouseArea { anchors.fill: parent; onClicked: kasten.modelData.dismiss() }

                    Timer {
                        running: !kasten.modelData.resident
                        interval: kasten.modelData.expireTimeout > 0 ? kasten.modelData.expireTimeout * 1000 : 5000
                        onTriggered: kasten.modelData.expire()
                    }
                }
            }
        }
    }
}
