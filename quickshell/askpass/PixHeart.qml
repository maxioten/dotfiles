import QtQuick
// A little heart in pixels.
Item {
    id: h
    property int c: 4
    property color color: "#ff8fb1"
    readonly property var rows: [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
    width: 7 * c; height: 6 * c
    Repeater {
        model: 42
        Rectangle {
            required property int index
            visible: h.rows[Math.floor(index / 7)][index % 7] === "#"
            x: index % 7 * h.c; y: Math.floor(index / 7) * h.c; width: h.c; height: h.c; color: h.color
        }
    }
}
