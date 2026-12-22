import QtQuick
import "pixelui" // PIXEL
PxRect {
    id: b
    property string label: ""
    property color tint: Theme.surface0
    property color ink: Theme.text
    property int size: 14
    signal clicked()
    radius: height / 2
    color: ma.containsMouse ? Qt.lighter(tint, 1.12) : tint
    scale: ma.pressed ? 0.95 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }
    Behavior on color { ColorAnimation { duration: 120 } }
    Text { anchors.centerIn: parent; text: b.label; color: b.ink; font { family: Theme.font; pixelSize: b.size; styleName: "Medium" } }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
