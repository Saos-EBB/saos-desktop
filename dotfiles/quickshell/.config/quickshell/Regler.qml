import QtQuick

// Waagerechter Regler. wert 0..max, Ziehen oder Klicken setzt, Mausrad ±5 %.
Item {
    id: r
    property real wert: 0
    property real max: 1
    property real grenze: max   // darüber pink (z. B. Lautstärke > 100 %)
    signal gesetzt(real neu)

    implicitHeight: 18

    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Farben.linie }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * Math.min(1, r.wert / r.max)
        height: 3
        color: r.wert > r.grenze + 0.0001 ? Farben.akzent2 : Farben.akzent
    }

    MouseArea {
        anchors.fill: parent
        function setzen(x) { r.gesetzt(Math.max(0, Math.min(1, x / width)) * r.max) }
        onPressed: m => setzen(m.x)
        onPositionChanged: m => { if (pressed) setzen(m.x) }
        onWheel: w => r.gesetzt(Math.max(0, Math.min(r.max, r.wert + (w.angleDelta.y > 0 ? 0.05 : -0.05) * r.max / (r.max > 1 ? 1.5 : 1))))
    }
}
