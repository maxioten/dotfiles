import QtQuick
import qs

// Text with a crisp dark shadow copy underneath.
Text {
    id: sh
    Text {
        z: -1
        x: sh.leftPadding + 1; y: 2
        text: sh.text; font: sh.font
        color: Qt.alpha(Theme.shade, 0.85)
    }
}
