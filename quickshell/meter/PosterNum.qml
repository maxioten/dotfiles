import QtQuick
import QtQuick.Shapes
import qs

// Huge chunky translucent number (Fredoka Bold, stretched taller) — the poster backdrop.
Item {
    id: pn
    property string text: "00"
    property real size: 120
    property real stretch: 1.3
    property color tint: Theme.accent
    property color tint2: Theme.mauve
    property real strength: 1.0

    TextMetrics { id: m; text: pn.text; font.family: "Pixelon UI"; font.styleName: "Bold"; font.pixelSize: pn.size; font.letterSpacing: pn.text.indexOf(".") >= 0 ? 0 : -pn.size * 0.02 }
    readonly property real glyphH: m.tightBoundingRect.height
    implicitWidth: m.advanceWidth
    implicitHeight: glyphH * stretch

    Shape {
        transform: Scale { yScale: pn.stretch }
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: pn.glyphH
                GradientStop { position: 0.0;  color: Qt.alpha(Qt.tint(pn.tint, Qt.alpha("#ffffff", 0.3)), 0.72 * pn.strength) }
                GradientStop { position: 0.55; color: Qt.alpha(pn.tint, 0.60 * pn.strength) }
                GradientStop { position: 1.0;  color: Qt.alpha(pn.tint2, 0.45 * pn.strength) }
            }
            PathText { text: pn.text; font: m.font }
        }
    }
}
