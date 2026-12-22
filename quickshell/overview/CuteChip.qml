import QtQuick

// Small button with a word on it
Item {
    id: c
    property string text
    property bool on: false
    property color tint: Cute.accent
    signal tapped()
    width: t.implicitWidth + 24; height: 28
    transform: Hop { press: m.pressed; high: 4 }
    PixBox { anchors.fill: parent; radius: 9; u: 3; color: c.on ? c.tint : Cute.isLight ? Qt.alpha("#ffffff", m.containsMouse ? 1 : 0.82) : Qt.alpha(Cute.wash, m.containsMouse ? 0.16 : 0.08) }      // light: a solid little card, readable on any wall
    Text { id: t; anchors.centerIn: parent; anchors.verticalCenterOffset: m.pressed ? 1 : 0; text: c.text; textFormat: Text.PlainText; color: c.on ? Cute.crust : Cute.isLight ? Cute.text : Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); c.tapped(); } }
}
