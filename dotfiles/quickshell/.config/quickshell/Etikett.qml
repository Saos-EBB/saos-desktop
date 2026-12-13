import QtQuick

// Text-Knopf im Leisten-Stil: grau, beim Überfahren hell, optional hervorgehoben.
// Links-Klick → links(), Rechts-Klick → rechts().
Text {
    id: e
    property bool hervor: false
    property color hervorFarbe: Farben.akzent
    signal links()
    signal rechts()

    color: hervor ? hervorFarbe : (maus.containsMouse ? Farben.text : Farben.gedimmt)
    font.family: Farben.schrift
    font.pixelSize: Farben.groesse + 2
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
