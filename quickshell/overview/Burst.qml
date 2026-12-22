import QtQuick

// A handful of pixel bits flying out of where you clicked: go(x, y)
Item {
    id: b
    property string art: "star"
    property color tint: Cute.accent
    property int k: -1                  // frame
    property real spin: 0
    property real size: 1
    visible: k >= 0
    function go(px, py, big) { x = Math.round(px); y = Math.round(py); size = big ? 1.9 : 1; spin = Math.random() * 6; k = 0; beat.restart(); }
    Timer { id: beat; interval: 42; repeat: true; onTriggered: if (++b.k > 7) { b.k = -1; stop(); } }
    Repeater {
        model: 8
        PixSprite {
            required property int index
            readonly property real a: b.spin + index / 8 * Math.PI * 2
            readonly property real r: [8, 18, 26, 32, 36, 39, 41, 42][Math.max(0, b.k)] * b.size * (index % 2 ? 0.75 : 1)
            art: index % 2 ? "dot" : b.art; c: 2; accent: index % 4 === 1 ? Cute.text : b.tint; body: b.tint
            x: Math.round((Math.cos(a) * r - width / 2) / 2) * 2
            y: Math.round((Math.sin(a) * r - height / 2 + Math.max(0, b.k) * Math.max(0, b.k) * 0.35) / 2) * 2
            opacity: b.k < 4 ? 1 : b.k < 6 ? 0.6 : 0.3
        }
    }
}
