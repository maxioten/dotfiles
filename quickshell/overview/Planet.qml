import QtQuick

// A pixel planet. kind 0 craters, 1 stripes and a ring, 2 sea and land, 3 spots. Light comes from the top left.
Canvas {
    id: s
    property int size: 80
    property color tint: Cute.accent
    property int kind: 0
    property int seed: 1
    property bool lit: false                // white edge while the rocket is here
    readonly property int u: 4
    readonly property int n: Math.round(size / u)
    readonly property int m: Math.round(n * 0.3)        // room for the ring
    width: (n + 2 * m) * u; height: (n + 2) * u
    renderStrategy: Canvas.Immediate
    readonly property string key: [size, tint, kind, seed, lit].join()
    onKeyChanged: requestPaint()
    onPaint: {
        let g = getContext("2d"), R = n / 2, W = n + 2 * m, H = n + 2, cx = W / 2, cy = H / 2, r0 = seed * 7919 % 2833;
        g.clearRect(0, 0, width, height);
        let rnd = () => (r0 = (r0 * 1103 + 377) % 2833) / 2833, put = (x, y, c) => { g.fillStyle = c; g.fillRect(x * u, y * u, u, u); };
        // light: a bright candy planet, soft shade (the plum mix + deep shadow made them muddy)
        let base = Cute.isLight ? Qt.tint(tint, Qt.alpha("#ffffff", 0.12)) : tint, light = String(Cute.isLight ? Qt.tint(base, Qt.alpha("#ffffff", 0.45)) : Qt.lighter(base, 1.12)), mid = String(base), dark = String(Qt.darker(base, Cute.isLight ? 1.12 : 1.22)), deep = String(Qt.darker(base, Cute.isLight ? 1.25 : 1.5));      // dark mode: clean candy like the Wi-Fi planets, no purple mixed in
        let mark = String(Qt.darker(base, Cute.isLight ? 1.1 : 1.17)), land = String(Qt.tint(base, Qt.alpha("#fff2f6", Cute.isLight ? 0.5 : 0.35)));
        let holes = []; for (let i = 0; i < 7; i++) holes.push([rnd() * n - R, rnd() * n - R, 1 + rnd() * n / 9]);
        let ring = (x, y) => { let a = (x - cx + 0.5), b = (y - cy + 0.5) + a * 0.22, d = Math.hypot(a / (R * 1.5), b / (R * 0.34)); return d < 1.02 && d > 0.78 ? b : null; };
        for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
            let a = x - cx + 0.5, b = y - cy + 0.5, d = Math.hypot(a, b), q = kind === 1 ? ring(x, y) : null;
            if (q !== null && (q > 0 || d >= R)) { put(x, y, q > 0 ? "#fbe5b8" : Cute.isLight ? "#f8a57c" : "#f0b47a"); continue; }
            if (d >= R + 1) continue;
            if (d >= R) { if (lit) put(x, y, "#fff6fa"); continue; }
            let sh = Math.hypot(a + R * 0.35, b + R * 0.35) / R, c = sh > 1.28 ? deep : sh > 1.02 ? dark : sh < 0.42 ? light : mid;
            if (sh <= 1.02) {
                if (kind === 1 && Math.floor((b + R + a * 0.1) / Math.max(2, n / 8)) % 2) c = mark;
                else if (kind === 2 && Math.sin(a * 0.5 + seed) + Math.cos(b * 0.62 + seed * 2) + Math.sin((a + b) * 0.3) > 0.75) c = land;
                else if (kind !== 1 && kind !== 2) for (let h of holes) if (Math.hypot(a - h[0], b - h[1]) < h[2]) c = kind ? land : mark;
            }
            put(x, y, c);
        }
    }
}
