import QtQuick

// A pixel tick box with words.
Item {
    id: c
    property bool checked: false
    property string text: ""
    property string sub: ""
    signal toggled(bool v)
    implicitWidth: 30 + words.implicitWidth; implicitHeight: Math.max(26, words.implicitHeight)
    PixBox { id: box; y: 2; width: 22; height: 22; radius: 4; color: c.checked ? Cute.pink : Cute.surface0; line: Qt.darker(Cute.crust, 1.2) }
    Text { visible: c.checked; anchors.centerIn: box; text: String.fromCodePoint(0xF012C); color: Cute.crust; font { family: Cute.icons; pixelSize: 16 } }
    Column {
        id: words; x: 32; spacing: 2
        Text { text: c.text; color: Cute.text; font { family: Cute.ui; pixelSize: 16 } }
        Text { visible: c.sub !== ""; text: c.sub; color: Cute.subtext; font { family: Cute.ui; pixelSize: 13 } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { c.checked = !c.checked; c.toggled(c.checked); } }
}
