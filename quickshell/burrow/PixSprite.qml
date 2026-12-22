import QtQuick
import "Pix.js" as Pix

// A drawing from pixel/make.py. `body` colours it, `level` fills it with liquid, `mood` awake | happy | sleepy,
// `look` = -1 0 1 (eyes left, middle, right), `alive` lets it blink.
Canvas {
    id: s
    property string art
    property int c: 4
    property color body: Cute.pink
    property color accent: Cute.accent
    property real level: -1
    property string mood: "awake"
    property int look: 0
    property bool alive: false
    property bool shut: false
    property int wave: 0
    property bool lamp: false
    readonly property var rows: Pix.art[art] || []
    width: rows.length ? rows[0].length * c : 0
    height: rows.length * c
    renderStrategy: Canvas.Immediate
    readonly property string key: [art, c, body, accent, Math.round(level * 60), mood, look, shut, wave, lamp, Cute.crust].join()
    onKeyChanged: requestPaint()
    Timer { running: s.alive && s.mood === "awake"; repeat: true; interval: s.shut ? 140 : 2600 + Math.random() * 1800; onTriggered: s.shut = !s.shut; onRunningChanged: s.shut = false }
    Timer { running: s.alive && (s.level >= 0 || s.art === "ufo"); repeat: true; interval: 420; onTriggered: { s.wave = (s.wave + 1) % 4; s.lamp = !s.lamp; } }
    onPaint: {
        let g = getContext("2d"), R = rows, n = R.length, ink = String(Cute.crust);
        g.clearRect(0, 0, width, height);
        let pal = { o: Qt.tint(Qt.darker(body, 2.1), Qt.alpha(Cute.crust, 0.35)), b: body, d: Qt.darker(body, 1.25), l: Qt.lighter(body, 1.18), h: "#ffffff", a: accent, k: Qt.tint(body, Qt.alpha(Cute.accent, 0.75)), m: ink, w: "#fff6fa",
            g: Qt.tint(Cute.surface1, Qt.alpha(body, 0.25)), s: Cute.mauve, y: lamp ? Cute.butter : Cute.peach, z: lamp ? Cute.peach : Cute.butter, p: Cute.accent };
        let empty = Cute.isLight ? Qt.tint("#ffffff", Qt.alpha(body, 0.24)) : Qt.tint(Cute.surface1, Qt.alpha(body, 0.18)), top = level < 0 ? -1 : 1 + (n - 3) * (1 - level);
        let eyes = mood === "sleepy" || shut ? "456" : mood === "happy" ? "246" : look < 0 ? "14" : look > 0 ? "36" : "25";
        for (let y = 0; y < n; y++)
            for (let x = 0; x < R[y].length; x++) {
                let k = R[y][x];
                if (k === ".") continue;
                let liquid = y >= top + (((x >> 1) + wave) % 4 < 2 ? 0 : 1) * (level < 0.98 ? 1 : 0), fill = level < 0 || liquid;
                let e = k >= "1" && k <= "6", c1;
                if (e && eyes.indexOf(k) >= 0 || k === "m") c1 = fill ? ink : Cute.text;
                else if (e || k === "b") c1 = fill ? pal.b : empty;
                else if (k === "k") c1 = fill ? pal.k : Qt.tint(empty, Qt.alpha(Cute.accent, 0.5));
                else c1 = pal[k] || k;
                g.fillStyle = String(c1);
                g.fillRect(x * c, y * c, c, c);
            }
    }
}
