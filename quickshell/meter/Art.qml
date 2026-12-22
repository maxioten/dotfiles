import QtQuick
import Quickshell

// A drawing on the wallpaper's own pixel grid (1 art pixel = 4 screen px), so a skin looks painted into the room.
//   draw(g)  things, in the raw colours of the video; Room lights them like the wallpaper (room.frag)
//   glow(g)  screens and lamps, shown as they are
// g.box(x, y, w, h, colour)  g.text(x, y, "ABC", colour)  g.map(x, y, rows, colour, size)
// g.wall(x0): from here on things hang on the wall, which runs away to the right. Its lines meet at row 124 of the
// wallpaper (measured on the old poster and the window sill); letters stay whole and only follow the line.
Item {
    id: a
    property int aw: 10
    property int ah: 10
    property int ax: 0                  // where it hangs in the 360 x 225 art pixels of the screen
    property int ay: 0
    property var draw: g => {}
    property var glow: g => {}
    readonly property int c: 4
    implicitWidth: aw * c; implicitHeight: ah * c
    width: implicitWidth; height: implicitHeight
    function redraw() { base.requestPaint(); lamps.requestPaint(); }
    function wide(s) { let w = 0; for (let ch of s) w += (font[ch] || font[" "])[0].length + 1; return w - 1; }
    function fit(s, w) {                // words as this font can write them: capitals, only letters it has, cut to w art pixels
        let t = Array.from(String(s).toUpperCase()).filter(ch => font[ch]).join("").trim();
        while (t && wide(t) > w) t = t.slice(0, -1);
        return t.trim();
    }
    function mix(c1, c2, t) { return String(Qt.tint(c1, Qt.alpha(c2, t))); }

    readonly property var font: ({
        " ": ["..", "..", "..", "..", ".."], ".": [".", ".", ".", ".", "#"], "%": ["#.#", "..#", ".#.", "#..", "#.#"], "°": ["##", "##", "..", "..", ".."], "-": ["...", "...", "###", "...", "..."], "/": ["..#", "..#", ".#.", "#..", "#.."], "!": ["#", "#", "#", ".", "#"], "+": ["...", ".#.", "###", ".#.", "..."], Q: ["###", "#.#", "#.#", "##.", ".##"], X: ["#.#", "#.#", ".#.", "#.#", "#.#"], Z: ["###", "..#", ".#.", "#..", "###"],
        "↓": [".#.", ".#.", ".#.", "###", ".#."], "↑": [".#.", "###", ".#.", ".#.", ".#."],
        "0": ["###", "#.#", "#.#", "#.#", "###"], "1": ["##.", ".#.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"], "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"], "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", "..#", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
        A: [".#.", "#.#", "###", "#.#", "#.#"], B: ["##.", "#.#", "##.", "#.#", "##."], C: ["###", "#..", "#..", "#..", "###"], D: ["##.", "#.#", "#.#", "#.#", "##."], E: ["###", "#..", "##.", "#..", "###"], F: ["###", "#..", "##.", "#..", "#.."],
        G: ["###", "#..", "#.#", "#.#", "###"], H: ["#.#", "#.#", "###", "#.#", "#.#"], I: ["###", ".#.", ".#.", ".#.", "###"], J: ["..#", "..#", "..#", "#.#", "###"], K: ["#.#", "#.#", "##.", "#.#", "#.#"], L: ["#..", "#..", "#..", "#..", "###"],
        M: ["#...#", "##.##", "#.#.#", "#...#", "#...#"], N: ["#..#", "##.#", "#.##", "#..#", "#..#"], O: ["###", "#.#", "#.#", "#.#", "###"], P: ["###", "#.#", "###", "#..", "#.."], R: ["##.", "#.#", "##.", "#.#", "#.#"],
        S: ["###", "#..", "###", "..#", "###"], T: ["###", ".#.", ".#.", ".#.", ".#."], U: ["#.#", "#.#", "#.#", "#.#", "###"], V: ["#.#", "#.#", "#.#", "#.#", ".#."], W: ["#...#", "#...#", "#.#.#", "##.##", "#...#"], Y: ["#.#", "#.#", ".#.", ".#.", ".#."]
    })
    function pen(ctx) {
        return {
            x0: -1,
            wall(x) { this.x0 = x; },
            at(x, y) { return this.x0 < 0 ? y : y + (x - this.x0) * (124 - a.ay - y) * 0.0018; },
            box(x, y, w, h, col) {
                ctx.fillStyle = String(col);
                if (this.x0 < 0) { ctx.fillRect(x * a.c, y * a.c, w * a.c, h * a.c); return; }
                for (let i = x; i < x + w; i++) { let t = Math.round(this.at(i, y)), b = Math.round(this.at(i, y + h)); ctx.fillRect(i * a.c, t * a.c, a.c, Math.max(1, b - t) * a.c); }
            },
            dot(x, y, w, h, col) { ctx.fillStyle = String(col); ctx.fillRect(x * a.c, y * a.c, w * a.c, h * a.c); },     // never slanted
            map(x, y, rows, col, k) {
                k = k || 1; ctx.fillStyle = String(col);
                let m = y + rows.length * k / 2; y += Math.round(this.at(x + rows[0].length * k / 2, m) - m);
                for (let j = 0; j < rows.length; j++) for (let i = 0; i < rows[j].length; i++) if (rows[j][i] === "#") ctx.fillRect((x + i * k) * a.c, (y + j * k) * a.c, k * a.c, k * a.c);
            },
            text(x, y, s, col) { for (let ch of s) { let f = a.font[ch] || a.font[" "]; this.map(x, y, f, col); x += f[0].length + 1; } }
        };
    }
    Image { id: lightMap; source: "file://" + Quickshell.env("HOME") + "/.config/cute/daynight/assets/dn-light.png"; visible: false }
    Canvas {
        id: base
        anchors.fill: parent
        onPaint: { let x = getContext("2d"); x.reset(); a.draw(a.pen(x)); }
        layer.enabled: true
        layer.effect: ShaderEffect {
            property variant light: lightMap
            property vector4d intMul: Room.intMul
            property vector4d winAdd: Room.winAdd
            property real monitor: Room.monitor
            property vector4d place: Qt.vector4d((a.ax + 20) / 400, a.ay / 225, a.aw / 400, a.ah / 225)
            fragmentShader: Qt.resolvedUrl("room.frag.qsb")
        }
    }
    Canvas { id: lamps; anchors.fill: parent; onPaint: { let x = getContext("2d"); x.reset(); a.glow(a.pen(x)); } }
}
