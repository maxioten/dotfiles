import QtQuick
import qs

// Title written top-to-bottom, one letter per line, with a sparkle on top.
Column {
    id: vl
    property string text
    property color glyphColor: Theme.accent
    property string glyph: "✦"
    spacing: 7
    Sh { text: vl.glyph; color: vl.glyphColor; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
    Repeater {
        model: vl.text.toUpperCase().split("")
        Sh {
            required property string modelData
            anchors.horizontalCenter: parent.horizontalCenter
            text: modelData
            color: Theme.text
            font.family: Theme.pixel
            font.pixelSize: 15
        }
    }
}
