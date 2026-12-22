import QtQuick
import QtQuick.Effects
import qs
import "pixelui" // PIXEL

// Skin container. Boxless by default: content floats on the wallpaper with a soft
// dark shadow behind it so text stays readable. Set `boxed: true` for the old card.
Item {
    id: card
    property bool boxed: false
    property bool heart: false
    default property alias content: inner.data
    property real pad: 18

    PxRect {
        anchors.fill: parent
        visible: card.boxed
        radius: Theme.radius
        color: Qt.alpha(Theme.base, Theme.cardAlpha)
        border.color: Qt.alpha(Theme.accent, 0.5)
        border.width: 1.5
    }

    Item {
        id: holder
        anchors.fill: parent

        Text {
            visible: card.heart
            text: "♡"
            color: Theme.accent
            font.pixelSize: 15
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
        }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: card.pad
        }

        layer.enabled: !card.boxed
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.alpha(Theme.shade, 0.95)
            shadowBlur: 0.45
            shadowScale: 1.0
            shadowVerticalOffset: 1.5
            shadowHorizontalOffset: 0
            blurMax: 16
        }
    }
}
