import QtQuick
// The mochi bunny (same art as the desktop pet). awake: studies with you · asleep: naps during breaks.
Item {
    id: b
    property real px: 1
    property bool asleep: false
    property bool up: false          // hop one art pixel
    implicitWidth: 16 * px; implicitHeight: 17 * px
    readonly property var pal: ({ o: "#6b3a4c", b: "#ffd3e6", s: "#f4a3c4", h: "#fff6fa", i: "#ff9fc0", m: "#c4566f", c: "#ff8fb1", e: "#4a2233" })
    readonly property var art: ["....oo....oo....", "...obio..oibo...", "...obio..oibo...", "...obio..oibo...", "...obiooooibo...",
        "...oobbbbbboo...", "..obbhbbbbbbbo..", ".obhbbbbbbbbbbo.", ".obbbbbbbbbbbbo.", "obbbbbbbbbbbbbbo", "obbbbbbbbbbbbbbo",
        "obccbbbmmbbbccbo", "obbbbbbbbbbbbbso", ".obbbbbbbbbbbso.", "..ossbbbbbbsso..", "...oooooooooo..."]
    onAsleepChanged: cv.requestPaint()
    Canvas {
        id: cv
        width: 16 * b.px; height: 16 * b.px
        y: b.up ? 0 : b.px
        onPaint: {
            let ctx = getContext("2d"); ctx.reset();
            let dot = (x, y, ch) => { ctx.fillStyle = b.pal[ch]; ctx.fillRect(x * b.px, y * b.px, b.px, b.px); };
            b.art.forEach((row, y) => { for (let x = 0; x < 16; x++) if (row[x] !== ".") dot(x, y, row[x]); });
            let eyes = b.asleep ? [[3, 10], [4, 10], [5, 10]] : [[4, 9], [5, 9], [4, 10], [5, 10]];
            eyes.forEach(e => { dot(e[0], e[1], "e"); dot(15 - e[0], e[1], "e"); });
        }
    }
}
