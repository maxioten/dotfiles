// My screenshot drawing desk: the puppy camera's "draw on it" opens the picture here, on an easel, with a raccoon painter.
// Serpantinum's screenshot.sh calls `satty`; for cute-cam only, ~/.local/share/cute-paint/satty (first on PATH) asks this
// desk instead and waits for it (IPC paint open IN OUT DONE). Saved = the picture written to OUT, then the script copies it
// and shows the notification as always. Crop is done by that shim with magick (the DONE file says where).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: d
    required property var theme
    property bool open: false
    property string src: ""
    property string out: ""
    property string doneFile: ""
    property real f: open ? 1 : 0
    Behavior on f { NumberAnimation { duration: d.open ? 220 : 150; easing.type: Easing.OutCubic } }
    visible: open || f > 0
    color: "transparent"
    mask: open ? null : nothing
    Region { id: nothing }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "cute-paint"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    readonly property color ink: "#3a1f2b"
    readonly property color wood: "#a8703f"
    property string tool: "pen"
    readonly property var tools: [
        { id: "pen", name: "pencil", key: "P", say: "doodle away!" },
        { id: "marker", name: "marker", key: "M", say: "highlight the good bits." },
        { id: "arrow", name: "arrow", key: "A", say: "point at it!" },
        { id: "box", name: "box", key: "B", say: "draw a box around it." },
        { id: "text", name: "words", key: "T", say: "click, then type." },
        { id: "tape", name: "hide", key: "H", say: "I didn't see anything..." },
        { id: "crop", name: "crop", key: "C", say: "keep only a part." }
    ]
    readonly property var paints: ["#ff5f8f", "#ff9fd0", "#b98cff", "#ff9a5c", "#ffd95c", "#5fd3c0", "#fff6fa", "#2b1820"]
    property color paint: paints[0]
    property int size: 1                // 0 small, 1 middle, 2 big
    property var ops: []                // what was drawn, in order (so undo can paint it all again)
    property var undone: []
    property var crop: null             // {x, y, w, h} in canvas units
    property var cur: null              // the stroke or shape being drawn
    property bool asked: false          // Esc once with changes: "toss it?"
    property string said: ""
    property int beat: 0
    Timer { running: d.open; repeat: true; interval: 450; onTriggered: d.beat++ }
    property int pointX: -1

    function begin(i, o, df) {
        src = i; out = o; doneFile = df; ops = []; undone = []; crop = null; cur = null; asked = false; said = ""; tool = "pen";
        open = true; keys.forceActiveFocus(); Cute.sfx("open");
        board.loadImage("file://" + i);
    }
    function finish(how) {
        if (!open) return;
        let msg = how;
        if (how === "saved") {
            board.flush();
            if (!board.save(d.out)) { d.said = "oh no, I couldn't save it!"; Cute.sfx("bad"); return; }
            if (d.crop) {
                let k = pic.sourceSize.width / board.width;
                msg += " " + [d.crop.w, d.crop.h, d.crop.x, d.crop.y].map(v => Math.max(0, Math.round(v * k))).join(" ");
            }
            Cute.sfx("ok");
        } else Cute.sfx("off");
        doneOut.setText(msg + "\n");
        open = false;
    }
    FileView { id: doneOut; path: d.doneFile; printErrors: false }
    function sizeOf(kind) { return ({ pen: [3, 6, 11], marker: [14, 24, 36], arrow: [4, 7, 11], box: [3, 6, 10], text: [18, 28, 42] })[kind][d.size]; }
    function push(op) { let o = ops.slice(); o.push(op); ops = o; undone = []; asked = false; board.redo_ = true; board.requestPaint(); }
    function undo() { if (!ops.length) return; let o = ops.slice(), u = undone.slice(); u.push(o.pop()); ops = o; undone = u; board.redo_ = true; board.requestPaint(); Cute.sfx("tick"); said = "oops, gone!"; }
    function redo() { if (!undone.length) return; let o = ops.slice(), u = undone.slice(); o.push(u.pop()); ops = o; undone = u; board.redo_ = true; board.requestPaint(); Cute.sfx("tick"); }
    function pick(t) { tool = t; said = ""; Cute.sfx("tick"); typing.done(true); }

    // ---- drawing one thing on a canvas context
    function draw(g, op) {
        g.save();
        g.lineCap = "square"; g.lineJoin = "miter";
        if (op.kind === "pen" || op.kind === "marker") {
            g.strokeStyle = String(op.col); g.lineWidth = op.w; g.globalAlpha = op.kind === "marker" ? 0.38 : 1;
            g.beginPath(); g.moveTo(op.pts[0].x, op.pts[0].y);
            for (let i = 1; i < op.pts.length; i++) g.lineTo(op.pts[i].x, op.pts[i].y);
            if (op.pts.length === 1) g.lineTo(op.pts[0].x + 0.1, op.pts[0].y);
            g.stroke();
        } else if (op.kind === "box") {
            g.strokeStyle = String(op.col); g.lineWidth = op.w;
            g.strokeRect(Math.min(op.a.x, op.b.x), Math.min(op.a.y, op.b.y), Math.abs(op.b.x - op.a.x), Math.abs(op.b.y - op.a.y));
        } else if (op.kind === "arrow") {
            let dx = op.b.x - op.a.x, dy = op.b.y - op.a.y, L = Math.max(1, Math.hypot(dx, dy)), ux = dx / L, uy = dy / L, h = op.w * 3.4;
            g.strokeStyle = String(op.col); g.fillStyle = String(op.col); g.lineWidth = op.w;
            g.beginPath(); g.moveTo(op.a.x, op.a.y); g.lineTo(op.b.x - ux * h * 0.8, op.b.y - uy * h * 0.8); g.stroke();
            g.beginPath(); g.moveTo(op.b.x, op.b.y);
            g.lineTo(op.b.x - ux * h - uy * h * 0.62, op.b.y - uy * h + ux * h * 0.62);
            g.lineTo(op.b.x - ux * h + uy * h * 0.62, op.b.y - uy * h - ux * h * 0.62);
            g.closePath(); g.fill();
        } else if (op.kind === "tape") {          // pixel tape over private bits: solid, with a few stripes
            let x = Math.min(op.a.x, op.b.x), y = Math.min(op.a.y, op.b.y), w = Math.abs(op.b.x - op.a.x), h = Math.abs(op.b.y - op.a.y);
            g.fillStyle = String(op.col); g.fillRect(x, y, w, h);
            g.save(); g.beginPath(); g.rect(x, y, w, h); g.clip();
            g.strokeStyle = String(Qt.alpha("#ffffff", 0.25)); g.lineWidth = 6;
            for (let s = -h; s < w; s += 18) { g.beginPath(); g.moveTo(x + s, y + h); g.lineTo(x + s + h, y); g.stroke(); }
            g.restore();
        } else if (op.kind === "text") {
            g.font = op.w + "px \"Pixelon\"";
            g.textBaseline = "top";
            g.fillStyle = String(op.col === "#2b1820" ? "#fff6fa" : "#2b1820"); g.globalAlpha = 0.9;      // a little outline so it reads anywhere
            for (let o of [[-2, 0], [2, 0], [0, -2], [0, 2]]) g.fillText(op.txt, op.p.x + o[0], op.p.y + o[1]);
            g.globalAlpha = 1; g.fillStyle = String(op.col); g.fillText(op.txt, op.p.x, op.p.y);
        }
        g.restore();
    }

    Item {
        anchors.fill: parent
        opacity: d.f
        Rectangle { anchors.fill: parent; color: Qt.rgba(0.13, 0.06, 0.10, 0.62) }

        Item {
            id: keys
            focus: d.open
            Keys.onPressed: e => {
                let ctrl = e.modifiers & Qt.ControlModifier;
                if (e.key === Qt.Key_Escape) {
                    if (d.crop && d.tool === "crop") { d.crop = null; d.said = "no crop then."; }
                    else if (d.ops.length && !d.asked) { d.asked = true; d.said = "toss it? Esc again, or Enter to keep it."; Cute.sfx("tick"); }
                    else d.finish("cancel");
                }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || ctrl && e.key === Qt.Key_S) d.finish("saved");
                else if (ctrl && (e.key === Qt.Key_Y || e.key === Qt.Key_Z && e.modifiers & Qt.ShiftModifier)) d.redo();
                else if (ctrl && e.key === Qt.Key_Z) d.undo();
                else if (!ctrl && e.text) {
                    let t = d.tools.find(x => x.key === e.text.toUpperCase());
                    if (t) d.pick(t.id);
                    else if (/^[1-8]$/.test(e.text)) { d.paint = d.paints[Number(e.text) - 1]; Cute.sfx("tick"); }
                    else if (e.text === "[" || e.text === "-") d.size = Math.max(0, d.size - 1);
                    else if (e.text === "]" || e.text === "=" || e.text === "+") d.size = Math.min(2, d.size + 1);
                    else return;
                } else return;
                e.accepted = true;
            }
        }

        // ---- the easel: legs behind, the picture in a wooden frame
        readonly property real maxW: parent.width - 120
        readonly property real maxH: parent.height - 250
        readonly property real k: pic.sourceSize.width > 0 ? Math.min(1, maxW / board.width, maxH / board.height) : 1
        Rectangle { x: parent.width / 2 - 170; y: frame.y + frame.height - 20; width: 14; height: parent.height - (frame.y + frame.height) - 40; color: Qt.darker(d.wood, 1.3) }
        Rectangle { x: parent.width / 2 + 156; y: frame.y + frame.height - 20; width: 14; height: parent.height - (frame.y + frame.height) - 40; color: Qt.darker(d.wood, 1.3) }
        Rectangle { x: parent.width / 2 - 7; y: frame.y - 30; width: 14; height: 40; color: Qt.darker(d.wood, 1.3) }
        Item {
            id: frame
            width: board.width * parent.k + 28; height: board.height * parent.k + 28
            x: Math.round((parent.width - width) / 2); y: Math.max(24, Math.round((parent.height - 190 - height) / 2))
            scale: 0.92 + 0.08 * d.f
            PixBox { anchors.fill: parent; radius: 10; u: 4; color: d.wood; line: d.ink }
            Rectangle { x: 10; y: 10; width: parent.width - 20; height: parent.height - 20; color: d.ink }
            Item {
                id: sheet
                x: 14; y: 14; width: board.width; height: board.height
                scale: parent.parent.k; transformOrigin: Item.TopLeft
                Image { id: pic; source: d.src ? "file://" + d.src : ""; visible: false; cache: false }
                Canvas {
                    id: board
                    // the picture's real pixels: canvas units are screen units (picture pixels / screen scale)
                    readonly property real dpr: d.screen ? d.screen.devicePixelRatio : 1
                    width: Math.max(1, Math.round(pic.sourceSize.width / dpr)); height: Math.max(1, Math.round(pic.sourceSize.height / dpr))
                    renderTarget: Canvas.Image; renderStrategy: Canvas.Immediate
                    property bool redo_: true
                    property var seg: null          // the newest bit of a stroke, painted on top without starting over
                    onImageLoaded: { redo_ = true; requestPaint(); }
                    function flush() { redo_ = true; paint(Qt.rect(0, 0, width, height)); }
                    onPaint: {
                        let g = getContext("2d");
                        if (redo_ || !seg) {
                            redo_ = false;
                            g.clearRect(0, 0, width, height);
                            if (isImageLoaded("file://" + d.src)) g.drawImage("file://" + d.src, 0, 0, width, height);
                            for (let op of d.ops) d.draw(g, op);
                            if (d.cur && (d.cur.kind === "pen" || d.cur.kind === "marker")) d.draw(g, d.cur);
                        } else if (seg) d.draw(g, seg);
                        seg = null;
                    }
                }
                Canvas {                            // shapes while dragging, and the crop cover
                    id: ghost
                    anchors.fill: board
                    onPaint: {
                        let g = getContext("2d"); g.clearRect(0, 0, width, height);
                        if (d.cur && d.cur.kind !== "pen" && d.cur.kind !== "marker") d.draw(g, d.cur);
                        let c = d.crop;
                        if (c && c.w > 2 && c.h > 2) {
                            g.fillStyle = "rgba(20,8,14,0.55)";
                            g.fillRect(0, 0, width, c.y); g.fillRect(0, c.y + c.h, width, height - c.y - c.h);
                            g.fillRect(0, c.y, c.x, c.h); g.fillRect(c.x + c.w, c.y, width - c.x - c.w, c.h);
                            g.strokeStyle = "#fff6fa"; g.lineWidth = 2; g.setLineDash([6, 4]); g.strokeRect(c.x, c.y, c.w, c.h);
                        }
                    }
                }
                MouseArea {
                    anchors.fill: board
                    hoverEnabled: true
                    cursorShape: d.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
                    property point a
                    onPositionChanged: e => {
                        d.pointX = e.x * parent.scale + frame.x;
                        if (!pressed || !d.cur) return;
                        let p = { x: e.x, y: e.y };
                        if (d.cur.kind === "pen" || d.cur.kind === "marker") {
                            if (d.cur.kind === "marker") { d.cur.pts.push(p); board.redo_ = true; board.requestPaint(); return; }
                            let last = d.cur.pts[d.cur.pts.length - 1]; d.cur.pts.push(p);
                            board.seg = { kind: "pen", col: d.cur.col, w: d.cur.w, pts: [last, p] }; board.requestPaint();
                        } else if (d.cur.kind === "crop") { d.crop = { x: Math.min(a.x, e.x), y: Math.min(a.y, e.y), w: Math.abs(e.x - a.x), h: Math.abs(e.y - a.y) }; ghost.requestPaint(); }
                        else { d.cur.b = p; ghost.requestPaint(); }
                    }
                    onExited: d.pointX = -1
                    onPressed: e => {
                        typing.done(true);
                        a = Qt.point(e.x, e.y);
                        let p = { x: e.x, y: e.y }, t = d.tool;
                        if (t === "text") { typing.at(e.x, e.y); return; }
                        if (t === "crop") { d.cur = { kind: "crop" }; d.crop = null; ghost.requestPaint(); return; }
                        d.cur = t === "pen" || t === "marker" ? { kind: t, col: d.paint, w: d.sizeOf(t), pts: [p] } : { kind: t, col: d.paint, w: d.sizeOf(t === "tape" ? "box" : t), a: p, b: p };
                        if (t === "pen") { board.seg = { kind: "pen", col: d.cur.col, w: d.cur.w, pts: [p] }; board.requestPaint(); }
                    }
                    onReleased: e => {
                        let c = d.cur; d.cur = null;
                        if (!c) return;
                        if (c.kind === "crop") { if (!d.crop || d.crop.w < 8 || d.crop.h < 8) d.crop = null; else { d.said = "Enter keeps just this part."; Cute.sfx("tick"); } ghost.requestPaint(); return; }
                        if ((c.kind === "box" || c.kind === "tape" || c.kind === "arrow") && Math.hypot(c.b.x - c.a.x, c.b.y - c.a.y) < 4) { ghost.requestPaint(); return; }
                        d.push(c); ghost.requestPaint();
                        if (c.kind === "tape") d.said = "all hidden!";
                    }
                }
                // typing words onto the picture
                Item {
                    id: typing
                    visible: false
                    property point p
                    function at(x, y) { p = Qt.point(x, y); input.text = ""; visible = true; input.forceActiveFocus(); }
                    function done(keep) {
                        if (!visible) return;
                        visible = false; keys.forceActiveFocus();
                        if (keep && input.text.trim()) d.push({ kind: "text", txt: input.text, col: d.paint, w: d.sizeOf("text"), p: { x: p.x, y: p.y } });
                    }
                    x: p.x; y: p.y
                    TextInput {
                        id: input
                        width: Math.max(40, contentWidth + 10)
                        color: d.paint; font { family: "Pixelon"; pixelSize: d.sizeOf("text") }
                        cursorDelegate: Rectangle { width: 3; color: d.paint; visible: input.activeFocus && d.beat % 2 === 0 }
                        Keys.onPressed: e => { if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { typing.done(true); e.accepted = true; } else if (e.key === Qt.Key_Escape) { typing.done(false); e.accepted = true; } }
                    }
                    Rectangle { y: input.height + 2; width: input.width; height: 2; color: d.paint; opacity: 0.6 }
                }
            }
        }

        // ---- the palette table at the bottom
        Item {
            id: table
            width: Math.min(parent.width - 40, 1140); height: 132
            x: Math.round((parent.width - width) / 2); y: parent.height - height - 22 + Math.round((1 - d.f) * 40)
            PixBox { anchors.fill: parent; radius: 14; u: 4; color: Qt.tint(Cute.base, Qt.alpha(d.wood, 0.75)); line: d.ink }
            // the raccoon, its words
            Item {
                x: 14; y: -88; width: 260; height: 220
                PixSprite {
                    id: racc
                    art: "racc"; c: 4; body: "#b9a9c4"; accent: Cute.accent; alive: d.open
                    x: 0; y: 0 - (d.beat % 8 === 0 ? 6 : 0)
                    mood: d.tool === "tape" ? "sleepy" : d.ops.length && d.beat % 6 === 0 ? "happy" : "awake"
                    look: d.pointX < 0 ? 1 : d.pointX < 300 ? 0 : 1
                    transform: Hop { id: rhop; press: rm.pressed; high: 10 }
                    MouseArea { id: rm; anchors.fill: parent; onClicked: { Cute.click(); d.said = ["you're an artist!", "more pink?", "I love it.", "nice lines!"][d.beat % 4]; } }
                }
                Item {
                    x: 96; y: 6; width: Math.min(300, saidT.implicitWidth + 22); height: 32
                    PixBox { anchors.fill: parent; radius: 8; u: 4; color: "#fff6fa" }
                    Rectangle { x: -6; y: 14; width: 6; height: 6; color: "#fff6fa" }
                    Text { id: saidT; anchors.centerIn: parent; color: d.ink; font { family: d.theme.font; pixelSize: 13 }
                        text: d.said || (d.tools.find(t => t.id === d.tool) || {}).say || "" }
                }
            }
            Row {
                x: 112; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 10; spacing: 14
                // tools
                Row {
                    spacing: 6
                    Repeater {
                        model: d.tools
                        Item {
                            id: tb
                            required property var modelData
                            readonly property bool on: d.tool === modelData.id
                            width: 64; height: 70
                            transform: Hop { press: tbm.pressed; high: 5 }
                            PixBox { anchors.fill: parent; radius: 8; u: 4; color: tb.on ? Cute.pink : tbm.containsMouse ? Qt.alpha("#fff6fa", 0.35) : Qt.alpha("#fff6fa", 0.18); line: tb.on ? "#fff6fa" : "transparent" }
                            Canvas {                            // a tiny pixel picture of each tool
                                x: 16; y: 8; width: 32; height: 32
                                property string kind: tb.modelData.id
                                property color tint: tb.on ? d.ink : "#fff6fa"
                                onTintChanged: requestPaint()
                                onPaint: {
                                    let g = getContext("2d"), u = 4, P = (x, y, w, h, c) => { g.fillStyle = String(c || tint); g.fillRect(x * u, y * u, (w || 1) * u, (h || 1) * u); };
                                    g.clearRect(0, 0, width, height);
                                    if (kind === "pen") { for (let i = 0; i < 5; i++) P(6 - i, 1 + i, 1, 1); P(1, 6); P(0, 7, 1, 1, d.paint); }
                                    else if (kind === "marker") { P(2, 2, 4, 3); P(3, 5, 2, 2); P(3, 7, 2, 1, d.paint); }
                                    else if (kind === "arrow") { for (let i = 0; i < 6; i++) P(1 + i, 6 - i); P(4, 1, 3, 1); P(6, 1, 1, 3); }
                                    else if (kind === "box") { P(1, 1, 6, 1); P(1, 6, 6, 1); P(1, 1, 1, 6); P(6, 1, 1, 6); }
                                    else if (kind === "text") { P(1, 1, 6, 1); P(3, 1, 2, 6); }
                                    else if (kind === "tape") { P(0, 2, 8, 4); for (let i = 0; i < 4; i++) P(i * 2 + 1, 3, 1, 2, Qt.alpha(Cute.shade, 0.5)); }
                                    else if (kind === "crop") { P(2, 0, 1, 6); P(2, 5, 6, 1); P(0, 2, 6, 1); P(5, 2, 1, 6); }
                                }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 46; text: tb.modelData.name; color: tb.on ? d.ink : "#fff6fa"; font { family: d.theme.font; pixelSize: 12 } }
                            MouseArea { id: tbm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.pick(tb.modelData.id) }
                        }
                    }
                }
                // paint blobs
                Grid {
                    columns: 4; spacing: 6; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: d.paints
                        Item {
                            id: pb
                            required property string modelData
                            readonly property bool on: Qt.colorEqual(d.paint, modelData)
                            width: 30; height: 30
                            transform: Hop { press: pbm.pressed; high: 4 }
                            PixBox { anchors.fill: parent; radius: 12; u: 4; color: pb.modelData; line: pb.on ? "#fff6fa" : d.ink }
                            Rectangle { visible: pb.on; anchors.centerIn: parent; width: 6; height: 6; color: pb.modelData === "#2b1820" ? "#fff6fa" : d.ink }
                            MouseArea { id: pbm; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { d.paint = pb.modelData; Cute.sfx("tick"); } }
                        }
                    }
                }
                // sizes
                Column {
                    spacing: 6; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: 3
                        Item {
                            id: sz
                            required property int index
                            width: 44; height: 20
                            PixBox { anchors.fill: parent; radius: 5; u: 2; color: d.size === sz.index ? Cute.butter : szm.containsMouse ? Qt.alpha("#fff6fa", 0.35) : Qt.alpha("#fff6fa", 0.18) }
                            Rectangle { anchors.centerIn: parent; width: 26; height: [2, 4, 8][sz.index]; color: d.size === sz.index ? d.ink : "#fff6fa" }
                            MouseArea { id: szm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { d.size = sz.index; Cute.sfx("tick"); } }
                        }
                    }
                }
                // undo / redo, toss, done
                Grid {
                    columns: 2; spacing: 6; anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: [["undo", () => d.undo(), d.ops.length > 0], ["redo", () => d.redo(), d.undone.length > 0], ["toss", () => d.finish("cancel"), true]]
                        Item {
                            id: ab
                            required property var modelData
                            width: 62; height: 30; opacity: modelData[2] ? 1 : 0.4
                            transform: Hop { press: abm.pressed; high: 4 }
                            PixBox { anchors.fill: parent; radius: 7; u: 4; color: abm.containsMouse ? Qt.alpha("#fff6fa", 0.35) : Qt.alpha("#fff6fa", 0.18) }
                            Text { anchors.centerIn: parent; text: ab.modelData[0]; color: "#fff6fa"; font { family: d.theme.font; pixelSize: 13 } }
                            MouseArea { id: abm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: ab.modelData[2]; onClicked: { Cute.click(); ab.modelData[1](); } }
                        }
                    }
                }
                Item {
                    width: 96; height: 70; anchors.verticalCenter: parent.verticalCenter
                    transform: Hop { press: okm.pressed; high: 6 }
                    PixBox { anchors.fill: parent; radius: 10; u: 4; color: okm.containsMouse ? Qt.lighter("#a3e6da", 1.1) : "#a3e6da"; line: d.ink }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: "done!"; color: d.ink; font { family: d.theme.font; pixelSize: 19 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 42; text: "save + copy"; color: Qt.alpha(d.ink, 0.65); font { family: d.theme.font; pixelSize: 11 } }
                    MouseArea { id: okm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: d.finish("saved") }
                }
            }
        }
        // bursts wherever you click on the table
        Item {
            anchors.fill: parent; z: 50
            PointHandler { acceptedButtons: Qt.LeftButton; onActiveChanged: if (active && point.pressPosition.y > table.y - 90) d.burst(point.pressPosition.x, point.pressPosition.y) }
            Repeater { id: bursts; model: 3; Burst { art: "sparkle"; tint: d.paint } }
        }
    }
    property int _b: 0
    function burst(x, y) { _b = (_b + 1) % 3; bursts.itemAt(_b).go(x, y, false); }
}
