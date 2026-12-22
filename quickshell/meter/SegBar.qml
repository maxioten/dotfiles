import QtQuick
import qs
import "pixelui" // PIXEL

// ▰▰▰▱▱ style meter made of rounded segments.
Row {
    id: bar
    property real value: 0          // 0..1
    property color fill: Theme.pink
    property int segments: 10
    property real segW: 12
    property real segH: 10
    spacing: 3

    Repeater {
        model: bar.segments
        PxRect {
            required property int index
            readonly property real lit: Math.max(0, Math.min(1, bar.value * bar.segments - index))
            width: bar.segW
            height: bar.segH
            radius: height / 2
            color: Qt.alpha(Theme.text, 0.22)
            PxRect {
                width: parent.width * parent.lit
                height: parent.height
                radius: parent.radius
                color: bar.fill
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }
}
