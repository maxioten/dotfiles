// Super+Shift+J: your notes, on a fridge door. Same file as Serpantinum's Notes panel and the notes widget
// (~/.local/state/cute/quickactions/notes.json). Click a note to read it on the big sheet; what you type is saved by itself.
// Checklists: "- [ ] thing" lines (NoteChecks.js). Ctrl+L makes a line a checklist item, Ctrl+Enter ticks it, Enter continues
// the list; in read mode the pixel boxes tick with a click.
import QtQuick
import Quickshell
import Quickshell.Io
import "NotesFormat.js" as Fmt
import "NoteChecks.js" as Chk

Pop {
    id: n
    tool: "notes"
    title: "notes"
    cardWidth: 884; ears: Qt.tint("#a9dcec", Qt.alpha(Cute.shade, 0.3))
    readonly property color ink: "#3a1f2b"
    readonly property color steel: "#a9dcec"
    readonly property var papers: ["#fbe3a6", "#ffc8e6", "#b8efdf", "#dcc8ff", "#ffcfae"]
    readonly property var magnets: ["flower", "love", "star", "bow", "sparkle"]
    readonly property string mine: Quickshell.env("QUICK_NOTE_FILE") || (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/cute/quickactions/notes.json"
    readonly property string file: Showcase.on ? Showcase.dir + "/notes.json" : mine      // showcase mode: a make-believe fridge (cute-showcase fills it)
    onFileChanged: { later.stop(); dirty = false; fresh = false; cur = ""; store.reload(); }      // never carry a note from one fridge to the other
    property var notes: []
    property bool ok: false             // the file was read; before that nothing is ever written
    property string err: ""
    property string query: ""
    property string cur: ""             // id of the note on the sheet
    property bool fresh: false          // it is a new one that isn't in the list yet
    property bool dirty: false
    property bool read: false
    property alias words: pen          // (for testing)
    property var gone: null             // the note just thrown away, for "undo"
    property int beat: 0
    readonly property var shown: { let q = query.toLowerCase(), l = notes.filter(x => !q || (x.title + "\n" + x.content).toLowerCase().includes(q)); return l.filter(x => x.pinned).concat(l.filter(x => !x.pinned)); }
    readonly property var note: notes.find(x => x.id === cur) ?? null
    readonly property bool typing: pen.activeFocus || head.activeFocus
    Timer { running: n.open; repeat: true; interval: 500; onTriggered: n.beat++ }

    function show() { err = ""; query = ""; gone = null; read = false; open = true; store.reload(); if (!pick(cur)) pick(shown.length ? shown[0].id : ""); desk.forceActiveFocus(); }
    onOpenChanged: if (!open) save()
    function auto(text) { let f = text.trim().split("\n")[0]; return f.length > 25 ? f.slice(0, 25) + "..." : f; }
    function hue(x) { let h = 0; for (let c of String(x.id)) h = (h * 31 + c.charCodeAt(0)) % 9973; return h; }
    function pick(id) {
        if (id === cur && (note || fresh)) return true;
        save();
        let x = notes.find(y => y.id === id);
        fresh = false; cur = x ? id : ""; filling = true; head.text = x ? x.title || "" : ""; pen.text = x ? x.content || "" : ""; filling = false; dirty = false;
        let i = shown.findIndex(y => y.id === id); if (i >= 0) door.positionViewAtIndex(i, GridView.Contain);
        return !!x;
    }
    property bool filling: false
    function add() { save(); query = ""; cur = "note_" + Date.now(); fresh = true; read = false; filling = true; head.text = ""; pen.text = ""; filling = false; dirty = false; pen.forceActiveFocus(); Cute.sfx("ok"); }
    function touched() { if (filling || !cur) return; dirty = true; later.restart(); }
    Timer { id: later; interval: 700; onTriggered: n.save() }
    function write(list) { notes = list; if (ok) store.setText(JSON.stringify(list)); }
    function save() {
        later.stop();
        if (!dirty || !cur || !ok) return;
        dirty = false;
        let c = pen.text, t = head.text.trim(), old = note, now = Date.now();
        if (!t && !c.trim()) return;                                            // an empty sheet isn't worth a magnet
        if (!t || old && t === auto(old.content || "") && t === old.title) t = auto(c) || t;       // the name came from the first line: keep it that way
        let x = Object.assign({}, old || { id: cur, pinned: false, createdAt: now }, { title: t, content: c, updatedAt: now });
        write(old ? notes.map(y => y.id === cur ? x : y) : [x].concat(notes));
        fresh = false;
        if (!head.activeFocus && head.text !== t) { filling = true; head.text = t; filling = false; }
    }
    function pin(id) { save(); let x = notes.find(y => y.id === id); if (!x) return; write(notes.map(y => y.id === id ? Object.assign({}, y, { pinned: !y.pinned }) : y)); Cute.sfx(x.pinned ? "off" : "on"); }
    function bin(id) {
        save(); let i = notes.findIndex(y => y.id === id);
        if (i < 0) { pick(shown.length ? shown[0].id : ""); return; }
        let at = shown.findIndex(y => y.id === id);
        gone = { note: notes[i], at: i }; forget.restart(); write(notes.filter(y => y.id !== id)); Cute.sfx("off"); desk.forceActiveFocus();
        cur = ""; pick(shown.length ? shown[Math.max(0, Math.min(at, shown.length - 1))].id : "");
    }
    function undo() { if (!gone) return; let l = notes.slice(); l.splice(Math.min(gone.at, l.length), 0, gone.note); let id = gone.note.id; gone = null; write(l); pick(id); Cute.sfx("ok"); }
    Timer { id: forget; interval: 8000; onTriggered: n.gone = null }
    function copy() { if (!pen.text) return; Quickshell.execDetached(["wl-copy", "--", pen.text]); said = "copied!"; hush.restart(); Cute.sfx("ok"); }
    property string said: ""
    Timer { id: hush; interval: 1400; onTriggered: n.said = "" }
    function move(d) { if (!shown.length) return; let i = shown.findIndex(x => x.id === cur); pick(shown[Math.max(0, Math.min(shown.length - 1, i < 0 ? 0 : i + d))].id); Cute.sfx("tick"); }
    // ---- checklists ----
    readonly property string checkImg: Qt.resolvedUrl("img/").toString().replace(/^file:\/\//, "")
    function lineAt(pos) { let t = pen.text, a = t.lastIndexOf("\n", pos - 1) + 1, b = t.indexOf("\n", pos); return { a: a, b: b < 0 ? t.length : b, text: t.slice(a, b < 0 ? t.length : b) }; }
    function checkLine() {                                  // Ctrl+L: this line becomes a checklist item, or stops being one
        let L = lineAt(pen.cursorPosition), m = L.text.match(Chk.CHECK);
        if (m) { let k = L.text.match(Chk.PREFIX)[0].length - m[1].length; pen.remove(L.a + m[1].length, L.a + m[1].length + k); }
        else { let b = L.text.match(/^(\s*)[-*+]\s+/); if (b) { pen.remove(L.a + b[1].length, L.a + b[0].length); pen.insert(L.a + b[1].length, "- [ ] "); } else pen.insert(L.a + L.text.match(/^\s*/)[0].length, "- [ ] "); }
        Cute.sfx("tick");
    }
    function tickLine() {                                   // Ctrl+Enter: tick or untick this line
        let L = lineAt(pen.cursorPosition), m = L.text.match(Chk.CHECK); if (!m) return false;
        let at = L.a + Chk.boxAt(L.text), keep = pen.cursorPosition;
        pen.remove(at, at + 1); pen.insert(at, m[2] === " " ? "x" : " "); pen.cursorPosition = keep;
        Cute.sfx(m[2] === " " ? "on" : "off"); return true;
    }
    function nextItem() {                                   // Enter inside a checklist: a new box, or the end of the list
        let L = lineAt(pen.cursorPosition), m = L.text.match(Chk.CHECK); if (!m) return false;
        if (!m[3].trim() && pen.cursorPosition === L.b) { pen.remove(L.a, L.b); return true; }       // empty item: the list ends here
        pen.insert(pen.cursorPosition, "\n" + m[1] + "- [ ] "); return true;
    }
    function addCheck() {                                   // the "checklist" button
        if (!cur) add();
        read = false; pen.forceActiveFocus();
        let L = lineAt(pen.cursorPosition);
        if (L.text.trim() === "") { pen.cursorPosition = L.a; pen.insert(L.a, "- [ ] "); }
        else if (Chk.CHECK.test(L.text)) { pen.cursorPosition = L.b; nextItem(); }
        else { pen.cursorPosition = L.b; pen.insert(L.b, "\n- [ ] "); }
    }
    function tickRead(i) { let keep = flick.contentY; pen.text = Chk.toggle(pen.text, i); save(); flick.contentY = keep; Cute.sfx("tick"); }

    function ago(ms) { let s = (Date.now() - ms) / 1000; return s < 90 ? "just now" : s < 5400 ? Math.round(s / 60) + " min ago" : s < 129600 ? Math.round(s / 3600) + " h ago" : s < 864000 ? Math.round(s / 86400) + " days ago" : Qt.formatDate(new Date(ms), "d MMM yyyy"); }

    FileView {
        id: store
        path: n.file; watchChanges: true; printErrors: false; blockLoading: true
        onFileChanged: reload()
        onLoaded: n.got(text())
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) { n.ok = true; n.notes = []; } else n.err = "can't read your notes"; }
    }
    function got(text) {
        let l = null;
        try { l = text.trim() ? JSON.parse(text) : []; } catch (e) {}
        if (!Array.isArray(l)) { ok = false; err = "the notes file looks damaged, so I leave it alone"; return; }
        ok = true; err = "";
        let was = note ? JSON.stringify(note) : ""; notes = l;
        if (cur && !dirty && !fresh && note && JSON.stringify(note) !== was) { filling = true; if (head.text !== note.title) head.text = note.title || ""; if (pen.text !== note.content) pen.text = note.content || ""; filling = false; }       // changed somewhere else
    }

    Item {
        id: scene
        width: parent.width; height: 478
        Item {
            id: desk                // keyboard when you are not typing in the sheet
            focus: n.open
            Keys.onPressed: e => {
                let ctrl = e.modifiers & Qt.ControlModifier;
                if (n.toolKey(e)) return;
                if (Vim.key(e, n.typing) === Qt.Key_Escape) { if (n.query) n.query = ""; else n.close(); }
                else if (ctrl && Vim.key(e, n.typing) === Qt.Key_N) n.add();
                else if (ctrl && Vim.key(e, n.typing) === Qt.Key_Z) n.undo();
                else if (ctrl && Vim.key(e, n.typing) === Qt.Key_C) n.copy();
                else if (ctrl && Vim.key(e, n.typing) === Qt.Key_P) n.pin(n.cur);
                else if (Vim.key(e, n.typing) === Qt.Key_Left) n.move(-1);
                else if (Vim.key(e, n.typing) === Qt.Key_Right) n.move(1);
                else if (Vim.key(e, n.typing) === Qt.Key_Up) n.move(-3);
                else if (Vim.key(e, n.typing) === Qt.Key_Down) n.move(3);
                else if (Vim.key(e, n.typing) === Qt.Key_Delete) n.bin(n.cur);
                else if (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) { if (!n.cur) n.add(); else { n.read = false; pen.forceActiveFocus(); pen.cursorPosition = pen.length; } }
                else if (Vim.key(e, n.typing) === Qt.Key_Backspace) n.query = n.query.slice(0, -1);
                else if (!ctrl && e.text && e.text >= " ") n.query += e.text;
                else return;
                e.accepted = true;
            }
        }

        // the fridge
        Rectangle { x: 14; y: 466; width: 500; height: 12; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
        Rectangle { x: 34; y: 458; width: 36; height: 16; color: Cute.crust }
        Rectangle { x: 456; y: 458; width: 36; height: 16; color: Cute.crust }
        PixBox { x: 0; y: 0; width: 528; height: 464; radius: 28; u: 4; color: n.steel; line: Qt.darker(n.steel, 2.1) }
        Rectangle { x: 10; y: 26; width: 6; height: 408; color: Qt.lighter(n.steel, 1.12) }
        Rectangle { x: 510; y: 26; width: 8; height: 412; color: Qt.darker(n.steel, 1.2) }
        Rectangle { x: 4; y: 82; width: 520; height: 6; color: Qt.darker(n.steel, 1.9) }
        Rectangle { x: 4; y: 88; width: 520; height: 4; color: Qt.lighter(n.steel, 1.12) }
        Repeater { model: [[26, 40], [104, 120]]; PixBox { required property var modelData; x: 486; y: modelData[0]; width: 16; height: modelData[1]; radius: 8; u: 4; color: "#fff6fa"; line: Qt.darker(n.steel, 1.9) } }
        Row {                       // letter magnets on the freezer
            x: 30; y: 18; spacing: 5
            Repeater {
                model: (n.query ? n.query.slice(-14) : "my notes").split("")
                Text { required property string modelData; required property int index; y: index % 2 ? 4 : -2; text: modelData === " " ? "  " : modelData; textFormat: Text.PlainText; color: ["#e8476f", "#3f7fd0", "#e0861f", "#3a9d6a", "#8a5fd0"][index % 5]; style: Text.Raised; styleColor: Qt.alpha(n.ink, 0.35); font { family: n.theme.font; pixelSize: 41 } }
            }
            Rectangle { visible: n.query !== ""; y: 8; width: 8; height: 32; color: "#e8476f"; opacity: n.beat % 2 ? 1 : 0.2 }
        }
        Text { anchors.right: parent.left; anchors.rightMargin: -474; y: 40; text: n.query ? n.shown.length + " found" : n.notes.length + (n.notes.length === 1 ? " note" : " notes"); color: Qt.darker(n.steel, 2.6); font { family: n.theme.font; pixelSize: 15 } }

        GridView {
            id: door
            x: 24; y: 98; width: 456; height: 356; clip: true
            cellWidth: 152; cellHeight: 120
            model: n.shown; cacheBuffer: 120; boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                id: it
                required property var modelData
                required property int index
                readonly property bool on: modelData.id === n.cur
                readonly property int h: n.hue(modelData)
                readonly property color paper: n.papers[h % 5]
                width: 152; height: 120
                Item {
                    x: 6; y: 8 + (it.on ? -3 : 0); width: 138; height: 106
                    rotation: it.on ? 0 : [-2, 1.5, -1, 2][it.h % 4]
                    transform: Hop { press: im.pressed; high: 5 }
                    Rectangle { x: 4; y: it.on ? 8 : 4; width: parent.width; height: parent.height; color: Qt.alpha(n.ink, 0.28) }
                    Rectangle { anchors.fill: parent; color: it.paper; border { width: it.on ? 4 : 0; color: "#ffffff" } }
                    Rectangle { x: parent.width - 14; y: parent.height - 14; width: 14; height: 14; color: Qt.darker(it.paper, 1.18) }
                    Text { x: 10; y: 16; width: parent.width - 20; text: it.modelData.title || "untitled"; textFormat: Text.PlainText; elide: Text.ElideRight; color: n.ink; font { family: n.theme.font; pixelSize: 15 } }
                    Text { x: 10; y: 37; width: parent.width - 20; height: 62; clip: true; text: Chk.preview(String(it.modelData.content || "").slice(0, 240)); textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight; lineHeight: 1.05; color: Qt.alpha(n.ink, 0.72); font { family: n.theme.font; pixelSize: 12 } }
                    Rectangle {                     // checklist progress: "2/5", mint when all are done
                        readonly property var cc: Chk.count(it.modelData.content)
                        visible: cc[1] > 0
                        x: parent.width - width - 18; y: parent.height - 20; width: ct.width + 10; height: 16
                        color: cc[0] === cc[1] ? "#8fdccd" : "#fff6fa"; border { width: 2; color: n.ink }
                        Text { id: ct; anchors.centerIn: parent; text: parent.cc[0] + "/" + parent.cc[1]; color: n.ink; font { family: n.theme.font; pixelSize: 11 } }
                    }
                    PixSprite { art: it.modelData.pinned ? "heart" : n.magnets[it.h % 5]; c: it.modelData.pinned ? 3 : 2; body: ["#e8476f", "#7fb7ee", "#ffb05f", "#b48cf0"][it.modelData.pinned ? 0 : (it.h >> 3) % 4]; accent: "#fff6fa"; x: (parent.width - width) / 2; y: -9 }
                }
                MouseArea { id: im; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { n.pick(it.modelData.id); desk.forceActiveFocus(); Cute.click(); } onDoubleClicked: { n.read = false; pen.forceActiveFocus(); } }
            }
            Text { visible: !n.shown.length; anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter; text: n.err || (n.query ? "nothing like that here" : "an empty fridge!\nCtrl+N writes your first note"); color: Qt.darker(n.steel, 2.6); font { family: n.theme.font; pixelSize: 15 } }
        }
        Rectangle { visible: door.contentHeight > door.height; x: 496; y: 246 + (n.steel ? 0 : 0); width: 6; height: 190; color: Qt.darker(n.steel, 1.25); Rectangle { width: 6; height: Math.max(20, parent.height * door.visibleArea.heightRatio); y: parent.height * door.visibleArea.yPosition; color: "#fff6fa" } }

        // the big sheet
        Item {
            id: sheet
            x: 552; y: 4; width: 296; height: 372
            readonly property color paper: n.cur ? n.papers[n.hue({ id: n.cur }) % 5] : "#fff6fa"
            visible: n.cur !== ""
            Rectangle { x: 6; y: 8; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
            Rectangle { anchors.fill: parent; color: "#fff6fa" }
            Rectangle { width: parent.width; height: 50; color: sheet.paper }
            Rectangle { y: 50; width: parent.width; height: 2; color: Qt.darker(sheet.paper, 1.25) }
            PixSprite { art: "heart"; c: 4; visible: !!n.note && !!n.note.pinned; body: "#e8476f"; accent: "#e8476f"; x: (parent.width - width) / 2; y: -14 }
            PixBox { visible: !n.note || !n.note.pinned; x: parent.width / 2 - 30; y: -8; width: 60; height: 18; radius: 6; u: 3; color: Cute.mauve }
            TextInput {
                id: head
                x: 16; y: 18; width: parent.width - 32; clip: true; selectByMouse: true
                color: n.ink; selectionColor: Cute.accent; font { family: n.theme.font; pixelSize: 19 }
                onTextChanged: n.touched()
                Keys.onPressed: e => { if (Vim.key(e, n.typing) === Qt.Key_Escape) desk.forceActiveFocus(); else if (Vim.key(e, n.typing) === Qt.Key_Tab || Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Down) pen.forceActiveFocus(); else if (e.modifiers & Qt.ControlModifier && Vim.key(e, n.typing) === Qt.Key_N) n.add(); else return; e.accepted = true; }
                Text { visible: !parent.text; text: "name (or leave it)"; color: Qt.alpha(n.ink, 0.4); font: parent.font }
            }
            Flickable {
                id: flick
                x: 16; y: 62; width: parent.width - 26; height: parent.height - 96; clip: true
                contentHeight: n.read ? pretty.height : pen.height; boundsBehavior: Flickable.StopAtBounds
                function follow() { let r = pen.cursorRectangle; if (contentY > r.y) contentY = r.y; else if (contentY + height < r.y + r.height) contentY = r.y + r.height - height; }
                Item {
                    visible: !n.read; width: flick.width; height: pen.height
                    Repeater { model: Math.ceil(Math.max(pen.height, flick.height) / 19); Rectangle { required property int index; y: 17 + index * 19; width: parent.width - 8; height: 1; color: Qt.alpha("#7fb7ee", 0.45) } }
                }
                TextEdit {
                    id: pen
                    visible: !n.read
                    width: flick.width - 8; height: Math.max(flick.height, contentHeight + 4)
                    wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
                    color: n.ink; selectionColor: Cute.accent; font { family: n.theme.font; pixelSize: 15 }
                    onTextChanged: n.touched()
                    onCursorRectangleChanged: flick.follow()
                    Keys.onPressed: e => {
                        let ctrl = e.modifiers & Qt.ControlModifier;
                        if (Vim.key(e, n.typing) === Qt.Key_Escape) { n.save(); desk.forceActiveFocus(); }
                        else if (ctrl && Vim.key(e, n.typing) === Qt.Key_N) n.add();
                        else if (ctrl && Vim.key(e, n.typing) === Qt.Key_S) n.save();
                        else if (ctrl && Vim.key(e, n.typing) === Qt.Key_L) n.checkLine();
                        else if (ctrl && (Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter)) n.tickLine();
                        else if ((Vim.key(e, n.typing) === Qt.Key_Return || Vim.key(e, n.typing) === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier) && n.nextItem()) {}
                        else if (Vim.key(e, n.typing) === Qt.Key_Tab) insert(cursorPosition, "    ");
                        else if (Vim.key(e, n.typing) === Qt.Key_Backtab) head.forceActiveFocus();
                        else return;
                        e.accepted = true;
                    }
                    cursorDelegate: Rectangle { width: 6; color: Cute.accent; opacity: n.beat % 2 ? 0.9 : 0.3; visible: pen.activeFocus }
                    Text { visible: !parent.text; text: "write something..."; color: Qt.alpha(n.ink, 0.4); font: parent.font }
                }
                Text { id: pretty; visible: n.read; width: flick.width - 8; wrapMode: Text.Wrap; textFormat: Text.RichText; text: n.read ? Chk.toHtml(pen.text, n.checkImg) : ""; color: n.ink; font { family: n.theme.font; pixelSize: 15 } onLinkActivated: l => { if (/^check:/.test(l)) n.tickRead(+l.slice(6)); else if (/^https?:/.test(l)) { Qt.openUrlExternally(l); n.close(); } }
                    HoverHandler { cursorShape: pretty.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor } }
            }
            Text { x: 16; y: parent.height - 24; text: n.said || (n.fresh ? "a new note" : n.dirty ? "writing..." : n.note ? n.ago(n.note.updatedAt) : ""); color: Qt.alpha(n.ink, 0.55); font { family: n.theme.font; pixelSize: 12 } }
        }

        // buttons, and the penguin who lives here
        Flow {
            x: 552; y: 392; width: 214; spacing: 8
            CuteChip { text: "new"; on: true; tint: Cute.butter; onTapped: n.add() }
            CuteChip { text: n.note && n.note.pinned ? "unpin" : "pin"; visible: !!n.note; onTapped: n.pin(n.cur) }
            CuteChip { text: "checklist"; tint: Cute.mint; onTapped: n.addCheck() }
            CuteChip { text: "copy"; visible: n.cur !== ""; onTapped: n.copy() }
            CuteChip { text: n.read ? "write" : "read"; visible: n.cur !== ""; onTapped: { n.read = !n.read; desk.forceActiveFocus(); } }
            CuteChip { text: "bin"; visible: n.cur !== ""; tint: Cute.warn; onTapped: n.bin(n.cur) }
            CuteChip { text: "undo"; visible: !!n.gone; on: true; tint: Cute.mint; onTapped: n.undo() }
        }
        Rectangle { x: 772; y: 466; width: 72; height: 8; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
        PixSprite { id: peng; art: "penguin"; c: 5; body: "#6f7fc4"; accent: "#ffb05f"; alive: n.open; mood: n.said || n.gone ? "happy" : "awake"; x: 768; y: 470 - height; transform: Hop { press: pm.pressed; high: 12 } MouseArea { id: pm; anchors.fill: parent; onClicked: Cute.click() } }
    }
    Text {
        width: parent.width; elide: Text.ElideRight
        text: n.err && n.shown.length ? n.err : n.typing ? "saved as you type    Ctrl+L checklist    Ctrl+Enter tick    Esc back to the fridge" : "arrows choose    Enter write    Ctrl+N new    Del bin    type to search    Tab next tool"
        color: Qt.alpha(n.theme.cText, 0.7); font { family: n.theme.font; pixelSize: 12 }
    }

    IpcHandler {                    // for testing: qs -c overview ipc call fridge do read|write|tick N|check|enter
        target: "fridge"
        function run(cmd: string, arg: string): string {
            if (cmd === "read") n.read = true; else if (cmd === "write") { n.read = false; pen.forceActiveFocus(); pen.cursorPosition = pen.length; }
            else if (cmd === "tick") n.tickRead(+arg); else if (cmd === "check") n.checkLine(); else if (cmd === "enter") n.nextItem();
            else if (cmd === "type") pen.insert(pen.cursorPosition, arg);
            else if (cmd === "first") n.pick(n.shown.length ? n.shown[0].id : "");
            return JSON.stringify({ cur: n.cur, text: pen.text, read: n.read });
        }
    }
    back: [
        Canvas {                    // kitchen: tiles and a checkered floor
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height, D = H - 72, wall = Cute.isLight ? Cute.candy("#ff7fa0", 0.32) : Qt.tint("#c97f8f", Qt.alpha(Cute.shade, 0.55)); g.clearRect(0, 0, W, H);
                g.fillStyle = String(wall); g.fillRect(0, 0, W, D);
                g.fillStyle = String(Qt.lighter(wall, 1.13)); for (let y = 0; y < D; y += 40) g.fillRect(0, y, W, 3); for (let x = 20; x < W; x += 40) g.fillRect(x, 0, 3, D);
                g.fillStyle = String(Qt.lighter(wall, 1.3)); for (let i = 0; i < 12; i++) { let x = 20 + (i * 7 % 22) * 40 + 17, y = (1 + i * 5 % 12) * 40 + 16; g.fillRect(x, y, 10, 10); g.fillRect(x - 4, y + 3, 18, 4); g.fillRect(x + 3, y - 4, 4, 18); }
                for (let y = D, r = 0; y < H; y += 24, r++) for (let x = 0, k = 0; x < W; x += 48, k++) { g.fillStyle = String((r + k) % 2 ? Qt.tint("#fff6fa", Qt.alpha(Cute.shade, 0.45)) : Qt.tint("#ff8fb1", Qt.alpha(Cute.shade, 0.5))); g.fillRect(x, y, 48, 24); }
                g.fillStyle = String(Qt.darker(wall, 1.5)); g.fillRect(0, D - 6, W, 6); g.fillRect(0, H - 40, W, 40);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        }
    ]
}
