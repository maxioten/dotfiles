import QtQuick

// Icon button
Item {
    id: b
    property string icon
    property bool on: false
    property bool usable: true
    property color tint: Cute.mauve
    property color color: "transparent"
    property int size: 40
    signal tapped()
    width: size; height: size
    opacity: usable ? 1 : 0.3
    transform: Hop { press: bm.pressed && b.usable }
    PixBox { anchors.fill: parent; radius: b.size * 0.34; u: 4; color: bm.containsMouse && b.usable ? Qt.alpha(Cute.wash, 0.15) : b.color }
    PixIcon { anchors.centerIn: parent; anchors.verticalCenterOffset: bm.pressed && b.usable ? 2 : 0; icon: b.icon; size: b.size * 0.52; color: b.on ? b.tint : Cute.text }
    Rectangle { visible: b.on; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 } width: 4; height: 4; color: b.tint }
    MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: b.usable ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (b.usable) { Cute.click(); b.tapped(); } }
}
