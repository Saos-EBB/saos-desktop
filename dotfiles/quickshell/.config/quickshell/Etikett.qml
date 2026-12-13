import QtQuick

// Text-Knopf der Leiste: Mexican Pride, normal pink, ausgewählt/überfahren blau,
// hervorgehoben in eigener Farbe (z. B. Akku-Warnung hell).
// Links-Klick → links(), Rechts-Klick → rechts().
Text {
    id: e
    property bool hervor: false
    property bool gewaehlt: false
    property color hervorFarbe: Farben.text
    signal links()
    signal rechts()

    color: hervor ? hervorFarbe : (gewaehlt || maus.containsMouse ? Farben.akzent : Farben.akzent2)
    font.family: Farben.leistenSchrift
    font.pixelSize: 18
    leftPadding: 10
    rightPadding: 10
    verticalAlignment: Text.AlignVCenter

    MouseArea {
        id: maus
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? e.rechts() : e.links()
    }
}
