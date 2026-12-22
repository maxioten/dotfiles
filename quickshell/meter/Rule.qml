import QtQuick
import qs
import "pixelui" // PIXEL

// Thin accent line with a little sparkle at its start: ✦────────
Row {
    id: r
    property real length: 200
    property color tint: Theme.accent
    property string glyph: "✦"
    spacing: 6
    Text {
        text: r.glyph
        color: r.tint
        font.pixelSize: 11
        anchors.verticalCenter: parent.verticalCenter
    }
    PxRect {
        width: r.length
        height: 1.5
        radius: 1
        anchors.verticalCenter: parent.verticalCenter
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(r.tint, 0.9) }
            GradientStop { position: 1; color: Qt.alpha(r.tint, 0.0) }
        }
    }
}
