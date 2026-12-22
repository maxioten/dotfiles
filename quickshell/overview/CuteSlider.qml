import QtQuick

// Row of pixel blocks with an icon you can tap (mute) and the number on the right. Drag, click or scroll.
Item {
    id: s
    property string icon
    property string label: ""
    property real value: 0              // 0..1
    property bool off: false            // muted look
    property color tint: Cute.accent
    property real least: 0
    signal moved(real v)
    signal iconTapped()
    property int notch: -1              // a faint tick every 10 %
    function slide(v) { let n = Math.round(v * 10); if (n !== notch) { if (notch >= 0) Cute.sfx("tick"); notch = n; } moved(v); }
    height: label ? 54 : 40
    readonly property real shown: ma.pressed ? ma.v : Math.max(0, Math.min(1, value))
    readonly property int blocks: 20
    Text { visible: s.label !== ""; x: 48; width: parent.width - 110; elide: Text.ElideRight; textFormat: Text.PlainText; text: s.label; color: Cute.subtext; font { family: Cute.font; pixelSize: 15 } }
    CuteIcon { id: ic; size: 40; anchors.bottom: parent.bottom; icon: s.icon; on: false; opacity: s.off ? 0.6 : 1; onTapped: s.iconTapped() }
    Item {
        id: track
        x: 50; width: parent.width - 50 - 54; height: 22
        anchors { bottom: parent.bottom; bottomMargin: 9 }
        readonly property real step: width / s.blocks
        Repeater {
            model: s.blocks
            Rectangle {
                required property int index
                readonly property bool lit: (index + 0.5) / s.blocks <= s.shown + 0.001
                readonly property bool last: index === Math.max(0, Math.ceil(s.shown * s.blocks - 0.5) - 1)
                x: Math.round(index * track.step); width: Math.round(track.step) - 3
                height: last ? 22 : 14; y: (22 - height) / 2
                color: lit ? (s.off ? Cute.overlay0 : last ? Cute.text : s.tint) : Cute.surface0
            }
        }
        MouseArea {
            id: ma
            property real v: 0
            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
            cursorShape: Qt.PointingHandCursor
            function at(x) { return Math.max(s.least, Math.min(1, Math.round(x / width * 50) / 50)); }
            onPressed: e => { v = at(e.x); s.slide(v); }
            onPositionChanged: e => { v = at(e.x); s.slide(v); }
            onWheel: e => s.slide(Math.max(s.least, Math.min(1, s.value + (e.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }
    Text { anchors { right: parent.right; rightMargin: 2; bottom: parent.bottom; bottomMargin: 10 } text: s.off ? "off" : Math.round(s.shown * 100) + "%"; color: Cute.text; font { family: Cute.font; pixelSize: 18 } }
}
