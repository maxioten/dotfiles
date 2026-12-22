// Super+C: things you copied, on a corkboard: pictures are polaroids, words are sticky notes, links are tags.
// Type to search, arrows pick one, Tab / Shift+Tab change the tab, Enter or click copies it again, Ctrl+P pins, Ctrl+S sends it to my phone (LocalSend), Delete removes, Esc closes.
// ~/.local/bin/cute-clip does the remembering (cliphist); pinned ones never disappear by themselves.
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

Pop {
    id: p
    title: "things I copied"
    cardWidth: 820; ears: Cute.peach
    property alias line: input
    property var all: []                    // { id, text, pinned, image, size, dim }
    property var hits: []
    property bool loaded: false
    property int at: 0
    property string want: "all"             // all | pictures | words | links | pinned
    readonly property var tabs: ["all", "pictures", "words", "links", "pinned"]
    function turn(d) { want = tabs[(tabs.indexOf(want) + d + tabs.length) % tabs.length]; Cute.sfx("tick", 0.6); }   // Tab / Shift+Tab
    property var places: ({})               // id -> { x, y, h }
    property real tall: 0
    property var falling: ({})              // ids that are dropping off the board
    property string took: ""                // the one you just copied
    readonly property var cur: hits[at] ?? null
    readonly property int colw: 187
    property int beat: 0
    Timer { running: p.open; repeat: true; interval: 480; onTriggered: p.beat++ }
    readonly property color cork: Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.46))
    readonly property color wood: Qt.tint(Cute.peach, Qt.alpha(Cute.shade, 0.7))
    function isLink(c) { return !c.image && /^(https?:\/\/|www\.)\S+$/i.test(c.text.trim()); }
    function hexOf(c) { let m = c.image ? null : c.text.trim().match(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i); return m ? m[0] : ""; }
    function picH(c) { let d = c.dim.split(" x ").map(Number); return d.length === 2 && d[0] > 0 ? Math.round(Math.max(64, Math.min(150, 152 * d[1] / d[0]))) : 100; }
    function tallOf(c) { return c.image ? picH(c) + 36 : hexOf(c) ? 96 : isLink(c) ? 84 : 34 + 18 * Math.min(6, Math.max(2, Math.ceil(c.text.trim().length / 17))); }
    function lay() {                        // each one goes where the board is emptiest, a little crooked
        let top = [16, 30, 20, 26], m = {};
        for (let c of hits) {
            let k = top.indexOf(Math.min(...top)), h = tallOf(c), s = 0; for (let ch of String(c.id)) s = (s * 31 + ch.charCodeAt(0)) % 997;
            m[c.id] = { x: 10 + k * colw + (s % 4) * 2, y: top[k], h: h, k: k, s: s }; top[k] += h + 16 + s % 3 * 4;
        }
        places = m; tall = hits.length ? Math.max(...top) : 0;
    }
    function look() { let q = cur ? places[cur.id] : null; if (!q) return; let y = q.y < board.contentY + 10 ? Math.max(0, q.y - 30) : q.y + q.h > board.contentY + board.height - 10 ? q.y + q.h + 18 - board.height : board.contentY; glide.to = Math.max(0, Math.min(Math.max(0, tall - board.height), y)); if (glide.to !== board.contentY) glide.restart(); }
    function go(i) { if (!hits.length) return; at = Math.max(0, Math.min(hits.length - 1, i)); look(); }
    function step(dx, dy) {                 // the nearest one in that direction
        if (!cur) return; let a = places[cur.id], best = -1, d0 = 1e9;
        hits.forEach((c, i) => { let b = places[c.id], d = 1e9; if (dx && b.k === a.k + dx) d = Math.abs(b.y + b.h / 2 - a.y - a.h / 2); if (dy && b.k === a.k && (b.y - a.y) * dy > 0) d = Math.abs(b.y - a.y); if (d < d0) { d0 = d; best = i; } });
        if (best >= 0) go(best);
    }
    property bool sure: false               // "clear all" asks once more
    readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR") + "/cute-clips"
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/cute-clip"
    function run(...a) { Quickshell.execDetached([tool].concat(a)); }
    Component.onDestruction: Quickshell.execDetached(["rm", "-rf", tmp])      // decoded pictures are only kept while this is open

    Process {
        id: lister
        command: ["sh", "-c", 'mkdir -p -m 700 "$1"; exec "$2" list', "sh", p.tmp, p.tool]
        stdout: StdioCollector {
            onStreamFinished: {
                p.all = text.split("\n").filter(l => l.indexOf("\t") > 0).map(l => {
                    let i = l.indexOf("\t"), id = l.slice(0, i), t = l.slice(i + 1), m = t.match(/^\[\[ binary data ([\d.]+ \w+) (\w+) (\d+x\d+)? ?\]\]$/);
                    return { id: id, text: t, pinned: id[0] === "p", image: !!m, size: m ? m[1] : "", dim: m ? (m[3] || "").replace("x", " x ") : "" };
                });
                let first = !p.loaded; p.loaded = true; p.refresh(first ? undefined : p.at);
            }
        }
    }
    function show() { sure = false; took = ""; want = "all"; input.text = ""; lister.running = true; open = true; input.forceActiveFocus(); }
    function refresh(keep) {
        let q = input.text.toLowerCase().trim().split(/\s+/).filter(x => x);
        hits = all.filter(c => !falling[c.id] && (want === "all" || (want === "pictures" ? c.image : want === "links" ? isLink(c) : want === "pinned" ? c.pinned : !c.image && !isLink(c)))
            && q.every(w => c.image ? "image picture gambar foto".indexOf(w) >= 0 : c.text.toLowerCase().indexOf(w) >= 0));
        lay(); at = Math.max(0, Math.min(hits.length - 1, keep ?? 0));
        if (keep === undefined) { glide.stop(); board.contentY = 0; } else look();
    }
    onWantChanged: if (loaded) refresh()
    function copy(i) { let c = hits[i ?? at]; if (!c || !open || took) return; run("copy", c.id); Cute.sfx("ok"); took = c.id; bye.start(); }
    Timer { id: bye; interval: 260; onTriggered: p.close() }
    function shed(l) { let f = Object.assign({}, falling); for (let c of l) f[c.id] = true; falling = f; refresh(at); sweep.restart(); }         // let them fall, then forget them
    Timer { id: sweep; interval: 900; onTriggered: { p.all = p.all.filter(x => !p.falling[x.id]); p.falling = {}; } }
    function drop(i) { let c = hits[i ?? at]; if (!c || took) return; run("drop", c.id); Cute.sfx("off"); shed([c]); }
    function send(i) { let c = hits[i ?? at]; if (!c || took) return; run("send", c.id); Cute.sfx("ok"); took = c.id; bye.start(); }   // Ctrl+S: to my phone (LocalSend)
    function pin(i) { let c = hits[i ?? at]; if (!c || pinner.running) return; Cute.sfx(c.pinned ? "off" : "on"); pinner.command = [tool, "pin", c.id]; pinner.running = true; }
    Process { id: pinner; onExited: lister.running = true }
    function wipe() { if (!sure) { sure = true; calm.restart(); return; } sure = false; run("wipe"); Cute.sfx("off"); shed(all.filter(x => !x.pinned)); }
    Timer { id: calm; interval: 2500; onTriggered: p.sure = false }

    component Paper: Rectangle {            // a sheet with a hard pixel shadow
        property bool up: false
        property color edge: "#fff6fa"
        Rectangle { z: -1; x: parent.up ? 8 : 4; y: parent.up ? 10 : 4; width: parent.width; height: parent.height; color: Qt.rgba(0.16, 0.05, 0.1, parent.up ? 0.45 : 0.35) }
        Rectangle { z: -1; visible: parent.up; x: -3; y: -3; width: parent.width + 6; height: parent.height + 6; color: parent.edge }
    }

    Item {
        width: parent.width; height: 40
        PxRect {
            width: 690; height: 40; radius: 20
            color: p.theme.cBase
            border.width: 2
            border.color: Qt.alpha(p.theme.cAccent, input.text ? 0.9 : 0.35)
            TextInput {
                id: input
                x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter
                color: p.theme.cText; clip: true
                font { family: p.theme.font; pixelSize: 15 }
                focus: p.open
                onTextChanged: if (p.open) p.refresh()
                Keys.onPressed: e => {
                    e.accepted = true;
                    if (Vim.key(e, true) === Qt.Key_Escape) p.close();
                    else if (Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter) p.copy();
                    else if (Vim.key(e, true) === Qt.Key_Down) p.step(0, 1);
                    else if (Vim.key(e, true) === Qt.Key_Up) p.step(0, -1);
                    else if (Vim.key(e, true) === Qt.Key_Left && !e.modifiers) p.step(-1, 0);
                    else if (Vim.key(e, true) === Qt.Key_Right && !e.modifiers) p.step(1, 0);
                    else if (Vim.key(e, true) === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier)) p.turn(1);
                    else if (Vim.key(e, true) === Qt.Key_Backtab || Vim.key(e, true) === Qt.Key_Tab) p.turn(-1);
                    else if (Vim.key(e, true) === Qt.Key_Home && !text) p.go(0);
                    else if (Vim.key(e, true) === Qt.Key_End && !text) p.go(p.hits.length - 1);
                    else if (Vim.key(e, true) === Qt.Key_P && (e.modifiers & Qt.ControlModifier)) p.pin();
                    else if (Vim.key(e, true) === Qt.Key_S && (e.modifiers & Qt.ControlModifier)) p.send();
                    else if (Vim.key(e, true) === Qt.Key_Delete && cursorPosition === text.length) p.drop();
                    else e.accepted = false;
                }
                Text { visible: !parent.text; text: "search the board…"; color: Qt.alpha(p.theme.cSub, 0.6); font: parent.font }
            }
        }
        PixSprite {                         // sits on the frame and looks at what you point at
            art: "clipper"; c: 4; body: Cute.mint; accent: Cute.peach; x: 713; y: 12 - 4 + (p.took ? -6 : 0)
            alive: p.open; mood: p.took ? "happy" : p.loaded && !p.hits.length ? "sleepy" : "awake"
            look: { let q = p.cur ? p.places[p.cur.id] : null; return !q ? 0 : q.k < 3 ? -1 : 0; }
        }
    }

    Item {                                  // the board
        width: parent.width; height: 424
        Rectangle { x: 4; y: 6; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.3) }
        Rectangle { anchors.fill: parent; color: p.wood }
        Rectangle { width: parent.width; height: 4; color: Qt.lighter(p.wood, 1.35) }
        Rectangle { y: parent.height - 4; width: parent.width; height: 4; color: Qt.darker(p.wood, 1.35) }
        Canvas {                            // cork
            x: 12; y: 12; width: parent.width - 24; height: parent.height - 24
            renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), r0 = 41, rnd = () => (r0 = (r0 * 1103 + 377) % 2833) / 2833, tone = [Qt.darker(p.cork, 1.1), Qt.lighter(p.cork, 1.07), Qt.darker(p.cork, 1.2)].map(String);
                g.fillStyle = String(p.cork); g.fillRect(0, 0, width, height);
                for (let i = 0; i < 900; i++) { g.fillStyle = tone[i % 7 === 0 ? 2 : i % 2]; g.fillRect(Math.floor(rnd() * width / 4) * 4, Math.floor(rnd() * height / 4) * 4, i % 3 ? 4 : 8, 4); }
                g.fillStyle = String(Qt.darker(p.wood, 1.5)); g.fillRect(0, 0, width, 6); g.fillRect(0, 0, 4, height);
            }
        }
        Flickable {
            id: board
            x: 12; y: 12; width: parent.width - 24; height: parent.height - 24
            clip: true; contentHeight: Math.max(height, p.tall); boundsBehavior: Flickable.StopAtBounds
            NumberAnimation { id: glide; target: board; property: "contentY"; duration: 160; easing.type: Easing.OutCubic }
            Repeater {
                model: ScriptModel { values: p.all; objectProp: "id" }
                Item {
                    id: it
                    required property var modelData
                    required property int index
                    readonly property var now: p.places[modelData.id] ?? null
                    property var last: ({ x: 0, y: 0, h: 80, k: 0, s: 0 })
                    onNowChanged: if (now) last = now
                    Component.onCompleted: { if (now) last = now; if (near) seen = true; }
                    readonly property bool gone: !!p.falling[modelData.id]
                    readonly property bool on: !!p.cur && p.cur.id === modelData.id
                    readonly property bool took: p.took === modelData.id
                    readonly property bool near: { let q = now ?? (gone ? last : null); return !!q && q.y < board.contentY + 620 && q.y + q.h > board.contentY - 220; }       // only these are drawn
                    property bool seen: false
                    onNearChanged: if (near) seen = true
                    readonly property int kind: modelData.image ? 0 : p.hexOf(modelData) ? 1 : p.isLink(modelData) ? 2 : 3
                    readonly property int click: p.hits.findIndex(c => c.id === modelData.id)
                    property real come: p.loaded && it.index > 24 ? 1 : 0
                    NumberAnimation on come { running: come < 1; from: 0; to: 1; duration: 240 + Math.min(it.index, 14) * 35; easing.type: Easing.OutBack }
                    property real fall: gone ? 1 : 0
                    Behavior on fall { SequentialAnimation { PauseAnimation { duration: it.last.s % 5 * 60 } NumberAnimation { duration: 420; easing.type: Easing.InQuad } } }
                    visible: (!!now || gone) && near
                    z: on || gone || took ? 5 : 0
                    x: last.x; y: last.y + fall * 520 - (1 - come) * 60
                    Behavior on x { enabled: it.come === 1; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    width: 172; height: last.h; opacity: Math.min(1, come * 1.5)
                    rotation: fall * (last.s % 2 ? 24 : -24)
                    Item {
                        id: body
                        anchors.fill: parent
                        y: 0
                        transform: Translate { y: it.took ? -14 : it.on ? -4 : 0; Behavior on y { NumberAnimation { duration: 90 } } }
                        rotation: it.kind === 0 && !it.on ? [-2, 1.5, 0, 2, -1][it.last.s % 5] : 0
                        Loader { anchors.fill: parent; active: it.seen; sourceComponent: [photo, paint, tag, note][it.kind] }

                        Component {
                            id: photo
                            Paper {                         // polaroid
                                up: it.on; color: "#fff2f6"; edge: Cute.accent
                                Rectangle { x: 8; y: 8; width: parent.width - 16; height: parent.height - 36; color: Cute.crust }
                                Image {
                                    id: pic
                                    readonly property string file: p.tmp + "/" + String(it.modelData.id).replace(":", "")
                                    x: 8; y: 8; width: parent.width - 16; height: parent.height - 36; asynchronous: true; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize.width: 312
                                    Process { running: true; command: [p.tool, "thumb", it.modelData.id, pic.file]; onExited: c => { if (c === 0) pic.source = "file://" + pic.file; } }
                                }
                                Text { visible: pic.status !== Image.Ready; anchors.centerIn: pic; text: pic.status === Image.Error ? "?" : "…"; color: Cute.pink; font { family: p.theme.font; pixelSize: 16 } }
                                Text { x: 10; y: parent.height - 22; text: it.modelData.dim || it.modelData.size; color: Qt.darker(Cute.overlay0, 1.5); font { family: p.theme.font; pixelSize: 12 } }
                            }
                        }
                        Component {
                            id: note
                            Paper {                         // sticky note
                                readonly property color ink: [Cute.butter, Cute.pink, Cute.mint, Cute.mauve, Cute.peach][it.last.s % 5]
                                up: it.on; color: ink
                                Rectangle { width: parent.width; height: 16; color: Qt.darker(parent.ink, 1.1) }
                                Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: 12; height: 12; color: Qt.darker(parent.ink, 1.25) }
                                Rectangle { anchors { right: parent.right; bottom: parent.bottom } width: 6; height: 6; color: Qt.darker(parent.ink, 1.5) }
                                Text { x: 10; y: 22; width: parent.width - 20; height: parent.height - 28; text: it.modelData.text.trim() || "(only spaces)"; textFormat: Text.PlainText; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: Math.max(1, Math.floor(height / 17)); lineHeightMode: Text.FixedHeight; lineHeight: 17; color: Cute.crust; font { family: p.theme.font; pixelSize: 13 } }
                            }
                        }
                        Component {
                            id: tag
                            Paper {                         // luggage tag
                                up: it.on; color: "#cfe3ff"; edge: Cute.accent
                                readonly property string bare: it.modelData.text.trim().replace(/^https?:\/\//i, "").replace(/^www\./i, "")
                                Rectangle { width: 8; height: parent.height; color: "#8fb4ec" }
                                Text { x: 18; y: 20; width: parent.width - 28; elide: Text.ElideRight; text: parent.bare.split(/[\/?#]/)[0]; textFormat: Text.PlainText; color: "#2c3f6e"; font { family: p.theme.font; pixelSize: 15 } }
                                Text { x: 18; y: 42; width: parent.width - 28; height: 34; text: parent.bare.slice(parent.bare.split(/[\/?#]/)[0].length) || "/"; textFormat: Text.PlainText; wrapMode: Text.WrapAnywhere; elide: Text.ElideRight; maximumLineCount: 2; color: "#5670a8"; font { family: p.theme.font; pixelSize: 11 } }
                            }
                        }
                        Component {
                            id: paint
                            Paper {                         // paint sample of a copied colour
                                up: it.on; color: "#fff2f6"; edge: Cute.accent
                                Rectangle { x: 6; y: 6; width: parent.width - 12; height: parent.height - 34; color: p.hexOf(it.modelData) || "black" }
                                Text { x: 10; y: parent.height - 22; text: p.hexOf(it.modelData); color: Cute.crust; font { family: p.theme.font; pixelSize: 13 } }
                            }
                        }
                        PixSprite { visible: it.modelData.pinned; art: "pushpin"; c: 3; accent: Cute.accent; body: Cute.accent; x: parent.width / 2 - 10; y: -8 }
                        Rectangle {                         // or a bit of striped tape
                            visible: !it.modelData.pinned; x: 56 + it.last.s % 3 * 8; y: -6; width: 48; height: 14; color: Qt.alpha([Cute.mint, Cute.pink, Cute.butter][it.last.s % 3], 0.85)
                            Row { x: 6; spacing: 6; Repeater { model: 4; Rectangle { width: 5; height: 14; color: Qt.rgba(1, 1, 1, 0.35) } } }
                        }
                    }
                    MouseArea {
                        property point was: Qt.point(-1, -1)
                        anchors.fill: parent; enabled: !it.gone; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onPositionChanged: e => { let q = mapToItem(null, e.x, e.y); if (was.x >= 0 && Math.abs(q.x - was.x) + Math.abs(q.y - was.y) > 1 && it.click >= 0) p.at = it.click; was = q; }
                        onClicked: if (it.click >= 0) { p.at = it.click; p.copy(it.click); }
                    }
                    Row {
                        visible: it.on && !it.took && !it.gone; anchors { right: parent.right; rightMargin: 2; bottom: parent.bottom; bottomMargin: 6 } spacing: 2
                        Repeater {
                            model: 2
                            Rectangle {
                                required property int index
                                width: 26; height: 26; color: bm.containsMouse ? Cute.accent : Cute.crust
                                PixIcon { anchors.centerIn: parent; icon: parent.index ? "󰅖" : it.modelData.pinned ? "󰐄" : "󰐃"; size: 15; color: bm.containsMouse ? Cute.crust : "#fff6fa" }
                                MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.index ? p.drop(it.click) : p.pin(it.click) }
                            }
                        }
                    }
                    Rectangle {                             // stamp
                        visible: it.took; anchors.centerIn: parent; width: st.implicitWidth + 20; height: 30; rotation: -8; color: Cute.accent
                        Rectangle { anchors { fill: parent; margins: 3 } color: "transparent"; border { width: 2; color: "#fff6fa" } }
                        Text { id: st; anchors.centerIn: parent; text: "copied!"; color: "#fff6fa"; font { family: p.theme.font; pixelSize: 16 } }
                    }
                }
            }
        }
        Rectangle {                         // how far down the board you are
            visible: p.tall > board.height; x: parent.width - 9; width: 6; height: Math.max(24, Math.round(board.height * board.height / p.tall / 4) * 4); y: 12 + Math.round((board.height - height) * board.contentY / Math.max(1, p.tall - board.height)); color: Cute.accent
        }
        Paper {
            visible: p.loaded && p.hits.length === 0; anchors.centerIn: parent; width: 200; height: 70; color: Cute.butter
            Text { anchors.centerIn: parent; text: p.all.length ? "nothing like that" : "nothing copied yet"; color: Cute.crust; font { family: p.theme.font; pixelSize: 15 } }
        }
    }
    Item {
        width: parent.width; height: 46
        Row {
            y: 2; spacing: 8
            Repeater { model: p.tabs; CuteChip { required property string modelData; text: modelData; on: p.want === modelData; onTapped: p.want = modelData } }
        }
        Text { y: 35; text: "arrows pick    Tab tabs    Enter copy    Ctrl+P pin    Ctrl+S to phone    Del remove"; color: Qt.alpha(p.theme.cSub, 0.8); font { family: p.theme.font; pixelSize: 11 } }
        Item {                              // the bin empties the board
            visible: p.all.some(c => !c.pinned); anchors.right: parent.right; width: bin.width + wipeText.implicitWidth + 12; height: 46
            Text { id: wipeText; y: 17; text: p.sure ? "sure? click again" : "clear all"; color: p.sure ? p.theme.cAccent : cm.containsMouse ? p.theme.cText : p.theme.cSub; font { family: p.theme.font; pixelSize: 13 } }
            PixSprite { id: bin; anchors.right: parent.right; y: 8; art: "bin"; c: 3; body: p.sure ? Cute.accent : cm.containsMouse ? Cute.pink : Cute.mauve; rotation: p.sure ? (p.beat % 2 ? 6 : -6) : 0 }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.wipe() }
        }
    }
    back: [
        Canvas {                            // striped wallpaper
            anchors.fill: parent
            renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                for (let x = 0, i = 0; x < W; x += 20, i++) { g.fillStyle = String(i % 2 ? Cute.surface0 : Qt.tint(Cute.surface0, Qt.alpha(Cute.shade, 0.22))); g.fillRect(x, 0, 20, H); }
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
