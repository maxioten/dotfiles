import QtQuick
import qs
import "pixelui" // PIXEL

// Thin line fading from `tint` to transparent; `value` (0..1) draws a brighter fill on top.
Item {
    id: fr
    property real length: 120
    property color tint: Theme.text
    property real value: -1
    implicitWidth: length
    implicitHeight: 2
    PxRect {
        anchors.fill: parent; radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(fr.tint, fr.value < 0 ? 1 : 0.35) }
            GradientStop { position: 1; color: Qt.alpha(fr.tint, 0) }
        }
    }
    PxRect {
        visible: fr.value >= 0
        height: 3; radius: 1.5
        anchors.verticalCenter: parent.verticalCenter
        width: fr.length * Math.max(0.03, Math.min(1, fr.value))
        color: fr.tint
        Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
    }
}
