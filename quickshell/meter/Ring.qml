import QtQuick
import qs

// Pixel ring gauge: faint blocks, coloured up to the value, number in the middle, label below.
Column {
    id: rg
    property real value: 0
    property string big: "00"
    property string unit: "%"
    property string label: ""
    property color tint: Theme.accent
    property real d: 76
    spacing: 6

    Item {
        width: rg.d; height: rg.d
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {                          // ring of pixel blocks, fills clockwise from the top
            model: 28
            Rectangle {
                required property int index
                readonly property real a: (index / 28 * 360 - 90) * Math.PI / 180
                readonly property bool lit: index / 28 < Math.max(0.03, Math.min(1, rg.value))
                width: 6; height: 6
                x: Math.round((rg.d / 2 + Math.cos(a) * (rg.d / 2 - 3)) / 2) * 2 - 3; y: Math.round((rg.d / 2 + Math.sin(a) * (rg.d / 2 - 3)) / 2) * 2 - 3
                color: lit ? rg.tint : Qt.alpha(Theme.text, 0.2)
            }
        }
        Row {
            anchors.centerIn: parent
            spacing: 1
            Sh { id: n; text: rg.big; color: Theme.text; font.family: Theme.display; font.pixelSize: 22 }
            Sh { text: rg.unit; color: rg.tint; font.family: Theme.pixel; font.pixelSize: 11; anchors.baseline: n.baseline }
        }
    }
    Tag { text: rg.label; anchors.horizontalCenter: parent.horizontalCenter }
}
