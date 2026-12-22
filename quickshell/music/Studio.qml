// Super+Shift+D: the fox's studio. A pixel drawing on an easel, 320 x 220 little squares. It stays there when you close this
// (~/.local/state/cute-draw.json); "save" puts a picture in Pictures/Drawings (draw.py).
import QtQuick
import Quickshell
import Quickshell.Io

Pop {
    id: n
    tool: "draw"; sign: Cute.crust
    title: "draw"
    cardWidth: 924; ears: "#ff9f5f"
    readonly property color ink: "#3a1f2b"
    readonly property int gw: 320
    readonly property int gh: 220
    readonly property int px: 2
    readonly property string file: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute-draw.json"
    property var cells: new Uint8Array(gw * gh)         // which colour each square has (number in `table`, 0 = paper)
    property var table: ["#fff6fa"]
    property var paints: ["#3a1f2b", "#ffffff", "#e8476f", "#ff8fb1", "#ff9f5f", "#fbd45f", "#7fc98f", "#4fa3a0", "#7fb7ee", "#4f63c4", "#b48cf0", "#a8703f"]
    property int slot: 2
    readonly property string colour: paints[slot]
    property string brush: "pencil"
    property int size: 1                // in sizes[]
    readonly property var sizes: [1, 2, 4, 8, 16]
    property bool chunky: false
    property bool mirror: false
    property bool mixing: false
    property var past: []
    property var future: []
    property bool dirty: false
    property string said: ""
    property int beat: 0
    Timer { running: n.open; repeat: true; interval: 500; onTriggered: n.beat++ }
    Timer { id: hush; interval: 2600; onTriggered: n.said = "" }
    function say(t) { said = t; hush.restart(); }
    readonly property var kit: [["pencil", "󰏫", "P"], ["brush", "󰃣", "B"], ["spray", "󰙥", "S"], ["line", "󰕞", "L"], ["fill", "󰉦", "F"], ["rubber", "󰇾", "E"]]

    function show() { said = ""; mixing = false; open = true; keys.forceActiveFocus(); board.all(); }
    onOpenChanged: if (!open) keepIt()
    function code(c) { c = String(c).toLowerCase(); let i = table.indexOf(c); if (i < 0) { if (table.length > 254) return 1; table.push(c); i = table.length - 1; } return i; }

    function remember() { past.push(cells.slice()); if (past.length > 40) past.shift(); future = []; pastChanged(); dirty = true; }
    function undo() { if (!past.length) return; future.push(cells); cells = past.pop(); pastChanged(); futureChanged(); dirty = true; board.all(); Cute.sfx("off"); }
    function redo() { if (!future.length) return; past.push(cells); cells = future.pop(); pastChanged(); futureChanged(); dirty = true; board.all(); Cute.sfx("on"); }
    function clear() { if (!cells.some(c => c)) return; remember(); cells = new Uint8Array(gw * gh); board.all(); Cute.sfx("off"); say("a fresh sheet (undo brings it back)"); }

    function box(x, y, w, h, c) {       // paint squares x..x+w
        let x1 = Math.min(gw, x + w), y1 = Math.min(gh, y + h); x = Math.max(0, x); y = Math.max(0, y); if (x1 <= x || y1 <= y) return;
        for (let j = y; j < y1; j++) cells.fill(c, j * gw + x, j * gw + x1);
        board.todo.push([x, y, x1 - x, y1 - y, c]);
    }
    function stamp(x, y, c) {
        let s = chunky ? Math.max(4, sizes[size]) : sizes[size];
        for (let m = 0; m < (mirror ? 2 : 1); m++) {
            let X = m ? gw - 1 - x : x;
            if (chunky) box(Math.floor(X / 4) * 4 - (s > 4 ? (s - 4) / 2 - (s - 4) / 2 % 4 : 0), Math.floor(y / 4) * 4 - (s > 4 ? (s - 4) / 2 - (s - 4) / 2 % 4 : 0), s, s, c);
            else if (brush === "spray") { let r = s + 3; for (let i = 0; i < s + 2; i++) { let a = Math.random() * 6.283, q = Math.sqrt(Math.random()) * r; box(Math.round(X + Math.cos(a) * q), Math.round(y + Math.sin(a) * q), 1, 1, c); } }
            else if (brush === "brush" && s > 1 || brush === "rubber" && s > 4) { let r = s * 0.75; for (let j = -Math.floor(r); j <= r; j++) { let k = Math.floor(Math.sqrt(r * r - j * j)); box(X - k, y + j, 2 * k + 1, 1, c); } }
            else box(X - (s >> 1), y - (s >> 1), s, s, c);
        }
    }
    function stroke(x0, y0, x1, y1, c) {
        let dx = Math.abs(x1 - x0), dy = Math.abs(y1 - y0), k = Math.max(1, chunky ? 1 : sizes[size] >> 2), l = Math.max(dx, dy);
        for (let i = 0; i <= l; i += k) stamp(Math.round(x0 + (x1 - x0) * (l ? i / l : 0)), Math.round(y0 + (y1 - y0) * (l ? i / l : 0)), c);
        stamp(x1, y1, c);
    }
    function fill(x, y, c) {            // bucket: everything of one colour that touches
        let was = cells[y * gw + x]; if (was === c) return;
        let st = [[x, y]];
        while (st.length) {
            let [a, b] = st.pop(), o = b * gw; if (cells[o + a] !== was) continue;
            let l = a, r = a; while (l > 0 && cells[o + l - 1] === was) l--; while (r < gw - 1 && cells[o + r + 1] === was) r++;
            cells.fill(c, o + l, o + r + 1);
            for (let d of [-1, 1]) { let q = b + d; if (q < 0 || q >= gh) continue; let run = false; for (let i = l; i <= r; i++) { let hit = cells[q * gw + i] === was; if (hit && !run) st.push([i, q]); run = hit; } }
        }
    }
    function down(x, y, rub) {
        remember(); let c = rub || brush === "rubber" ? 0 : code(colour);
        if (brush === "fill" && !rub) { fill(x, y, c); if (mirror) fill(gw - 1 - x, y, c); board.all(); Cute.sfx("ok"); }
        else if (brush !== "line" || rub) { stamp(x, y, c); board.requestPaint(); }
    }
    function move(x0, y0, x1, y1, rub) { if (brush === "fill" && !rub || brush === "line" && !rub) return; stroke(x0, y0, x1, y1, rub || brush === "rubber" ? 0 : code(colour)); board.requestPaint(); }
    function up(x0, y0, x1, y1, rub) { if (brush === "line" && !rub) { stroke(x0, y0, x1, y1, code(colour)); board.requestPaint(); } }

    function pack() { let o = [], c = cells[0], k = 0; for (let v of cells) if (v === c) k++; else { o.push(k, c); c = v; k = 1; } o.push(k, c); return JSON.stringify({ w: gw, h: gh, table: table, paints: paints, rle: o }); }
    function keepIt() { if (!dirty) return; dirty = false; store.setText(pack()); }
    function send(what) { if (out.running) return; dirty = true; keepIt(); out.command = ["python3", Quickshell.shellPath("draw.py"), what, file]; out.running = true; }
    Process { id: out; stdout: StdioCollector { onStreamFinished: { let t = text.trim(); if (t) { n.say(t === "clipboard" ? "copied!" : "saved in Pictures/Drawings"); Cute.sfx("ok"); } } } onExited: c => { if (c !== 0) { n.say("that didn't work"); Cute.sfx("bad"); } } }
    FileView {
        id: store
        path: n.file; blockLoading: true; blockWrites: true; printErrors: false
        onLoaded: {
            try {
                let d = JSON.parse(text()); if (d.w !== n.gw || d.h !== n.gh) return;
                let a = new Uint8Array(n.gw * n.gh), p = 0; for (let i = 0; i < d.rle.length; i += 2) { a.fill(d.rle[i + 1], p, p + d.rle[i]); p += d.rle[i]; }
                n.table = d.table; n.cells = a; if (d.paints && d.paints.length === 12) n.paints = d.paints;
            } catch (e) {}
        }
    }

    Item {
        id: scene
        width: parent.width; height: 470
        Item {
            id: keys
            focus: n.open
            Keys.onPressed: e => {
                let ctrl = e.modifiers & Qt.ControlModifier, t = e.text.toLowerCase();
                if (n.toolKey(e)) return;
                if (e.key === Qt.Key_Escape) { if (n.mixing) n.mixing = false; else n.close(); }
                else if (ctrl && e.key === Qt.Key_Z) { if (e.modifiers & Qt.ShiftModifier) n.redo(); else n.undo(); }
                else if (ctrl && e.key === Qt.Key_Y) n.redo();
                else if (ctrl && e.key === Qt.Key_S) n.send("save");
                else if (ctrl && e.key === Qt.Key_C) n.send("copy");
                else if (ctrl) return;
                else if (t === "[" || e.key === Qt.Key_Down) n.size = Math.max(0, n.size - 1);
                else if (t === "]" || e.key === Qt.Key_Up) n.size = Math.min(4, n.size + 1);
                else if (e.key === Qt.Key_Left) n.slot = (n.slot + 11) % 12;
                else if (e.key === Qt.Key_Right) n.slot = (n.slot + 1) % 12;
                else if (/^[0-9]$/.test(t)) n.slot = (Number(t) + 9) % 10;
                else if (t === "m") n.mirror = !n.mirror;
                else if (t === "g") n.chunky = !n.chunky;
                else { let k = n.kit.find(x => x[2].toLowerCase() === t); if (!k) return; n.brush = k[0]; }
                Cute.sfx("tick"); e.accepted = true;
            }
        }

        // the easel
        Rectangle { x: 318; y: -26; width: 20; height: 40; color: "#a8703f" } Rectangle { x: 318; y: -26; width: 4; height: 40; color: "#c98f5a" }
        Rectangle { x: 80; y: 440; width: 16; height: 60; color: "#8a5830" } Rectangle { x: 560; y: 440; width: 16; height: 60; color: "#8a5830" }
        Rectangle { x: 10; y: 12; width: 652; height: 452; color: Qt.rgba(0.1, 0, 0.05, 0.35) }
        Rectangle { x: 0; y: 4; width: 656; height: 454; color: "#e9d3dc" }
        Rectangle { x: 0; y: 454; width: 656; height: 14; color: "#a8703f" } Rectangle { x: 0; y: 454; width: 656; height: 4; color: "#c98f5a" }
        Canvas {
            id: board
            property var todo: []
            property bool whole: true
            function all() { whole = true; requestPaint(); }
            x: 8; y: 10; width: n.gw * n.px; height: n.gh * n.px; renderStrategy: Canvas.Immediate
            onAvailableChanged: if (available) all()
            onPaint: {
                let g = getContext("2d"), p = n.px;
                if (whole) {
                    whole = false; todo = []; g.fillStyle = n.table[0]; g.fillRect(0, 0, width, height);
                    for (let y = 0; y < n.gh; y++) for (let x = 0, o = y * n.gw; x < n.gw;) { let c = n.cells[o + x], e = x + 1; while (e < n.gw && n.cells[o + e] === c) e++; if (c) { g.fillStyle = n.table[c]; g.fillRect(x * p, y * p, (e - x) * p, p); } x = e; }
                }
                for (let [x, y, w, h, c] of todo) { g.fillStyle = n.table[c]; g.fillRect(x * p, y * p, w * p, h * p); }
                todo = [];
            }
            Text { visible: !n.past.length && !n.dirty && !n.cells.some(c => c); anchors.centerIn: parent; text: "draw something!"; color: Qt.alpha(n.ink, Cute.isLight ? 0.45 : 0.25); font { family: n.theme.font; pixelSize: 31 } }
            Rectangle { visible: n.mirror; x: 319; width: 2; height: parent.height; color: Qt.alpha(Cute.accent, 0.35) }
            Repeater { model: n.chunky ? 79 : 0; Rectangle { required property int index; x: (index + 1) * 8; width: 1; height: 440; color: Qt.alpha(n.ink, 0.06) } }
            Repeater { model: n.chunky ? 54 : 0; Rectangle { required property int index; y: (index + 1) * 8; height: 1; width: 640; color: Qt.alpha(n.ink, 0.06) } }
            Repeater {                  // line on its way
                model: hand.pressed && n.brush === "line" && !hand.rub ? 40 : 0
                Rectangle { required property int index; x: (hand.x0 + (hand.x1 - hand.x0) * index / 39) * 2 - 1; y: (hand.y0 + (hand.y1 - hand.y0) * index / 39) * 2 - 1; width: 4; height: 4; color: n.colour }
            }
            Rectangle {                 // how big the brush is
                readonly property int s: (n.chunky ? Math.max(4, n.sizes[n.size]) : n.sizes[n.size] * (n.brush === "brush" ? 1.5 : 1) + (n.brush === "spray" ? 6 + n.sizes[n.size] : 0)) * 2
                visible: hand.containsMouse && n.brush !== "fill"; width: Math.max(6, s); height: width; x: hand.mouseX - width / 2; y: hand.mouseY - height / 2; color: "transparent"; border { width: 1; color: Qt.alpha(n.ink, 0.6) }
            }
            MouseArea {
                id: hand
                property int x0: 0
                property int y0: 0
                property int x1: 0
                property int y1: 0
                property bool rub: false
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.CrossCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                function gx(m) { return Math.max(0, Math.min(n.gw - 1, Math.floor(m.x / n.px))); }
                function gy(m) { return Math.max(0, Math.min(n.gh - 1, Math.floor(m.y / n.px))); }
                onPressed: m => { x0 = x1 = gx(m); y0 = y1 = gy(m); rub = m.button === Qt.RightButton; n.mixing = false;
                    if (m.button === Qt.MiddleButton) { let c = n.cells[y0 * n.gw + x0]; let i = n.paints.findIndex(p => p.toLowerCase() === n.table[c]); if (i >= 0) n.slot = i; m.accepted = false; return; }
                    n.down(x0, y0, rub); }
                onPositionChanged: m => { if (!pressed) return; let a = gx(m), b = gy(m); if (n.brush === "line" && !rub) { x1 = a; y1 = b; return; } n.move(x1, y1, a, b, rub); x1 = a; y1 = b; }
                onReleased: n.up(x0, y0, x1, y1, rub)
                onWheel: w => n.size = Math.max(0, Math.min(4, n.size + (w.angleDelta.y > 0 ? 1 : -1)))
            }
        }

        // the fox, and the things on the right
        Item {
            x: 676; y: 0; width: 212; height: 470
            PixSprite { art: "foxy"; c: 6; body: "#ff9f5f"; accent: "#ff6f9c"; alive: n.open; mood: n.said ? "happy" : "awake"; look: -1; x: 100; y: -22; transform: Hop { press: fm.pressed; high: 10 } MouseArea { id: fm; anchors.fill: parent; onClicked: Cute.click() } }
            Rectangle { x: 0; y: 92; width: 212; height: 10; color: "#a8703f" }
            Rectangle { x: 0; y: 102; width: 212; height: 4; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            PixSprite { art: "mug"; c: 4; body: n.colour; accent: "#fff6fa"; x: 12; y: 92 - height }
            Rectangle { x: 26; y: 40; width: 4; height: 22; color: "#fbe3a6" } Rectangle { x: 26; y: 34; width: 4; height: 6; color: n.colour }

            Grid {                      // tools
                x: 2; y: 118; columns: 3; spacing: 8
                Repeater {
                    model: n.kit
                    Item {
                        id: t
                        required property var modelData
                        readonly property bool on: n.brush === modelData[0]
                        width: 64; height: 46
                        transform: Hop { press: tm.pressed; high: 4 }
                        PixBox { anchors.fill: parent; radius: 10; u: 4; color: t.on ? Cute.butter : tm.containsMouse ? Cute.surface1 : Cute.surface0; line: Cute.isLight && !t.on ? Cute.surface2 : "transparent" }
                        PixIcon { anchors.centerIn: parent; icon: t.modelData[1]; size: 26; color: t.on || Cute.isLight ? n.ink : "#fff6fa" }
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { n.brush = t.modelData[0]; Cute.click(); } }
                    }
                }
            }
            Row {                       // sizes
                x: 2; y: 228; spacing: 5
                Repeater {
                    model: 5
                    Item { id: z; required property int index; width: 37; height: 36
                        PixBox { anchors.fill: parent; radius: 8; u: 4; color: n.size === z.index ? Cute.pink : zm.containsMouse ? Cute.surface1 : Cute.surface0; line: Cute.isLight && n.size !== z.index ? Cute.surface2 : "transparent" }
                        Rectangle { anchors.centerIn: parent; width: 4 + z.index * 4; height: width; color: n.size === z.index || Cute.isLight ? n.ink : "#fff6fa" }
                        MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { n.size = z.index; Cute.click(); } } }
                }
            }
            PixBox { x: -4; y: 274; width: 218; height: 128; radius: 40; u: 4; color: "#d9a56a"; line: "#8a5830" }            // wooden palette
            PixBox { x: 172; y: 366; width: 24; height: 20; radius: 8; u: 4; color: "#8a5830" }
            Grid {
                visible: !n.mixing; x: 18; y: 288; columns: 5; spacing: 6
                Repeater {
                    model: 12
                    Item { id: p; required property int index; width: 31; height: 29
                        transform: Hop { press: cm.pressed; high: 4 }
                        PixBox { anchors.fill: parent; radius: 10; u: 4; color: n.paints[p.index]; line: n.slot === p.index ? "#fff6fa" : Qt.darker(n.paints[p.index], 1.5) }
                        Rectangle { visible: n.slot === p.index; x: 13; y: 12; width: 6; height: 6; color: p.index === 1 ? n.ink : "#fff6fa" }
                        MouseArea { id: cm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.slot = p.index; if (n.brush === "rubber") n.brush = "pencil"; Cute.click(); } } }
                }
            }
            Item { visible: !n.mixing; x: 92; y: 358; width: 68; height: 29; PixBox { anchors.fill: parent; radius: 8; u: 4; color: mm.containsMouse ? "#fff6fa" : Cute.butter } Text { anchors.centerIn: parent; text: "mix"; color: n.ink; font { family: n.theme.font; pixelSize: 15 } } MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { n.mixing = true; Cute.click(); } } }
            Grid {                      // mixing: a new colour for the chosen blob
                visible: n.mixing; x: 13; y: 286; columns: 13; spacing: 0
                Repeater {
                    model: 78
                    Rectangle { required property int index; readonly property int r: Math.floor(index / 13); readonly property int k: index % 13; width: 14; height: 17
                        color: k === 12 ? Qt.hsva(0, 0, 1 - r / 5, 1) : Qt.hsva(k / 12, [0.22, 0.45, 0.7, 0.8, 0.75, 0.65][r], [1, 1, 0.97, 0.8, 0.58, 0.36][r], 1)
                        border { width: xm.containsMouse ? 2 : 0; color: "#ffffff" }
                        MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { let l = n.paints.slice(); l[n.slot] = String(parent.color).slice(0, 7); n.paints = l; n.mixing = false; n.dirty = true; Cute.sfx("ok"); } } }
                }
            }
            Flow {
                x: 0; y: 410; width: 222; spacing: 6
                CuteChip { text: "undo"; opacity: n.past.length ? 1 : 0.4; onTapped: n.undo() }
                CuteChip { text: "redo"; opacity: n.future.length ? 1 : 0.4; onTapped: n.redo() }
                CuteChip { text: "clear"; onTapped: n.clear() }
                CuteChip { text: "mirror"; on: n.mirror; tint: Cute.mint; onTapped: n.mirror = !n.mirror }
                CuteChip { text: "chunky"; on: n.chunky; tint: Cute.mint; onTapped: n.chunky = !n.chunky }
            }
        }
    }
    Item {
        width: parent.width; height: 28
        Row { spacing: 8; CuteChip { text: "save"; on: true; tint: Cute.butter; onTapped: n.send("save") } CuteChip { text: "copy"; on: true; tint: Cute.pink; onTapped: n.send("copy") } }
        Text { x: 136; anchors.verticalCenter: parent.verticalCenter; text: n.said || "right button rubs out    wheel size    P B S L F E tools    Ctrl+Z undo    Ctrl+S save"; color: n.said ? Cute.butter : Qt.alpha(n.theme.cText, 0.7); font { family: n.theme.font; pixelSize: 12 } }
    }

    back: [
        Canvas {                        // studio: green wall with paint splashes, wooden floor
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = H - 82, wall = Cute.isLight ? Cute.candy("#3fc4b4", 0.4) : Qt.tint("#6fae9c", Qt.alpha(Cute.shade, 0.62)), wood = Cute.isLight ? Cute.floorLight : Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.64)); g.clearRect(0, 0, W, H);
                g.fillStyle = String(wall); g.fillRect(0, 0, W, D); g.fillStyle = String(Qt.lighter(wall, 1.1)); for (let x = 0; x < W; x += 64) g.fillRect(x, 0, 4, D);
                for (let [x, y, c] of [[150, 14, "#ff8fb1"], [520, 22, "#fbd45f"], [690, 40, "#7fb7ee"], [716, 20, "#b48cf0"]]) { g.fillStyle = String(Qt.tint(c, Qt.alpha(Cute.shade, 0.35))); g.fillRect(x, y, 16, 12); g.fillRect(x + 4, y - 4, 8, 20); g.fillRect(x + 20, y + 10, 4, 4); g.fillRect(x - 8, y + 2, 4, 4); g.fillRect(x + 6, y + 18, 4, 8); }
                g.fillStyle = String(wood); g.fillRect(0, D, W, H - D); g.fillStyle = String(Qt.lighter(wood, 1.2)); g.fillRect(0, D, W, 4);
                g.fillStyle = String(Qt.darker(wood, 1.15)); for (let y = D + 26, r = 0; y < H; y += 26, r++) { g.fillRect(0, y, W, 3); for (let x = 60 + r % 2 * 90; x < W; x += 180) g.fillRect(x, y - 26, 3, 26); }
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
