import QtQuick

// A pixel button: a peach plank, pink when it's the main one, red-ish when it deletes.
Item {
    id: b
    property string text: ""
    property int glyph: 0
    property bool primary: false
    property bool danger: false
    property bool on: true
    property bool small: false
    signal clicked()
    implicitWidth: row.implicitWidth + (small ? 20 : 28)
    implicitHeight: small ? 32 : 40
    opacity: on ? 1 : 0.45
    readonly property color fill: danger ? Cute.warn : primary ? Cute.pink : Cute.peach
    PixBox { anchors.fill: parent; radius: 8; color: ma.pressed ? Qt.darker(b.fill, 1.12) : ma.containsMouse ? Qt.lighter(b.fill, 1.06) : Qt.tint(b.fill, Qt.alpha(Cute.shade, b.primary || b.danger ? 0 : 0.18)); line: Qt.darker(Cute.crust, 1.2) }
    Row {
        id: row; anchors.centerIn: parent; spacing: 8
        Text { visible: b.glyph > 0; text: b.glyph > 0 ? String.fromCodePoint(b.glyph) : ""; color: Cute.crust; font { family: Cute.icons; pixelSize: b.small ? 16 : 18 } anchors.verticalCenter: parent.verticalCenter }
        Text { visible: b.text !== ""; text: b.text; color: Cute.crust; font { family: Cute.ui; pixelSize: b.small ? 15 : 16 } anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: b.on; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
