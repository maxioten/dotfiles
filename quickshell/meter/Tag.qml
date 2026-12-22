import QtQuick
import qs

// Tiny spaced-out pixel label, e.g. "CPU", "NOW PLAYING".
Text {
    font.family: Theme.pixel
    font.pixelSize: 12
    font.letterSpacing: 2.5
    color: Theme.subtext
    font.capitalization: Font.AllUppercase
}
