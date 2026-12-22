import QtQuick

// A pixel card over a dimmed window. Put what goes inside as children; `art` is the character on its corner.
Item {
    id: d
    property bool open: false
    property string title: ""
    property string art: ""
    property color artBody: Cute.pink
    property int cardWidth: 480
    default property alias content: inner.data
    signal closed()
    function close() { open = false; closed(); }
    anchors.fill: parent
    visible: open
    z: 50
    Rectangle { anchors.fill: parent; color: Qt.alpha(Cute.shade, 0.6) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: d.close(); onWheel: w => w.accepted = true }
    Item {
        id: card
        width: Math.min(d.cardWidth, d.width - 24); height: inner.implicitHeight + 92
        anchors.centerIn: parent
        scale: Math.min(1, (d.height - 24) / Math.max(1, height))      // a short window shrinks a tall card to fit
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }        // clicks inside don't close it
        PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.base; line: Qt.darker(Cute.crust, 1.25) }
        PixBox { x: 4; y: 4; width: parent.width - 8; height: 52; radius: 12; color: Qt.tint(Cute.base, Qt.alpha(Cute.peach, 0.14)) }
        Text { x: 24; y: 16; text: d.title; color: Cute.text; font { family: Cute.font; pixelSize: 20 } width: parent.width - 48 - (d.art ? 70 : 0); elide: Text.ElideRight }
        PixSprite { visible: d.art !== ""; art: d.art || "mole"; c: 3; body: d.artBody; accent: Cute.accent; alive: d.open; anchors { right: parent.right; rightMargin: 18; bottom: parent.top; bottomMargin: -50 } }
        Column { id: inner; x: 24; y: 72; width: parent.width - 48; spacing: 14 }
    }
}
