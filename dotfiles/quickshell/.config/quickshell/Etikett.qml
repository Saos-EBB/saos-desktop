import QtQuick

// Text-Knopf der Leiste: Mexican Pride, Schrift im SAOS-Verlauf (rot -> pink -> lila -> blau).
// Ausgewählt/überfahren: fett und Verlaufslinie darunter.
// Hervorgehoben in eigener, fester Farbe (z. B. Timer neon, Akku-Warnung hell).
// Links-Klick → links(), Rechts-Klick → rechts().
Item {
    id: e
    property string text: ""
    property bool hervor: false
    property bool gewaehlt: false
    property color hervorFarbe: Farben.text
    signal links()
    signal rechts()

    implicitWidth: t.implicitWidth
    implicitHeight: t.implicitHeight

    Text {
        id: t
        anchors.fill: parent
        textFormat: e.hervor ? Text.PlainText : Text.RichText
        text: e.hervor ? e.text : Farben.verlaufHtml(e.text)
        color: e.hervorFarbe
        font.family: Farben.leistenSchrift
        font.pixelSize: 18
        font.bold: e.gewaehlt || maus.containsMouse
        leftPadding: 10
        rightPadding: 10
        verticalAlignment: Text.AlignVCenter
    }

    Rectangle {   // Markierung für ausgewählt/überfahren
        visible: !e.hervor && (e.gewaehlt || maus.containsMouse)
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom
                  leftMargin: 8; rightMargin: 8; bottomMargin: 3 }
        height: 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0;  color: Farben.verlauf[0] }
            GradientStop { position: 0.33; color: Farben.verlauf[1] }
            GradientStop { position: 0.66; color: Farben.verlauf[2] }
            GradientStop { position: 1.0;  color: Farben.verlauf[3] }
        }
    }

    MouseArea {
        id: maus
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? e.rechts() : e.links()
    }
}
