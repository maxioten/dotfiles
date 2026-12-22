import QtQuick

// Properties: what a thing is, how big, when it was made / changed, who may read / change / run it,
// which app opens it, and its checksums.
Dialog {
    id: p
    property var bw
    property var paths: []
    property var info: null
    property string sizeText: "counting..."
    property string inside: ""
    property var sums: null
    property bool summing: false
    property string app: ""
    readonly property bool one: paths.length === 1
    readonly property string path: paths.length ? paths[0] : ""
    readonly property bool isDir: one && info && info.mime === "inode/directory"
    title: one ? Store.base(path) : Store.things(paths.length)
    art: "owl"
    artBody: Cute.mauve
    cardWidth: 560

    function show(list) {
        paths = list; info = null; sums = null; summing = false; sizeText = "counting..."; inside = ""; app = ""; open = true;
        if (one) Store.call(["info", path], r => { if (r.ok) p.info = r; });
        Store.call(["size", ...list], r => {
            if (!r.ok) { p.sizeText = "?"; return; }
            p.sizeText = bw.sizeOf(r.bytes) + (r.bytes >= 1024 ? "  (" + r.bytes.toLocaleString(Qt.locale("en_US"), "f", 0) + " bytes)" : "");
            p.inside = (r.dirs || r.files > 1 || !p.one) ? Store.things(r.files) + (r.dirs ? " in " + (r.dirs === 1 ? "1 folder" : r.dirs + " folders") : "") : "";
            if (p.one && p.isDir) Store.setSize(p.path, r.bytes);
        });
        if (one) Store.call(["apps", path], r => { if (r.ok && r.apps.length) p.app = r.apps[0].name; });
    }
    function when(t) { return t ? Qt.formatDateTime(new Date(t * 1000), "d MMM yyyy, HH:mm") : "unknown"; }
    function bit(b) { return info ? (info.mode & b) !== 0 : false; }
    function flip(b) {
        if (!info || !info.mine) return;
        let m = info.mode ^ b;
        Store.call(["chmod", path, m.toString(8)], r => { if (r.ok) { let i = Object.assign({}, p.info); i.mode = m; p.info = i; } else bw.say("oops: " + r.err); });
    }

    Row {
        spacing: 18; width: parent.width
        FileIcon { kind: p.one ? (p.isDir ? "folder" : p.bw.kindOf(Store.base(p.path), false)) : "folder"; c: 4
            tint: p.one && Store.looks[p.path] && Store.looks[p.path].color ? Store.looks[p.path].color : Cute.pink }
        Column {
            width: parent.width - 82; spacing: 4
            Text { width: parent.width; text: p.one ? Store.base(p.path) : Store.things(p.paths.length) + " picked"; elide: Text.ElideMiddle; color: Cute.text; font { family: Cute.ui; pixelSize: 19 } }
            Text { width: parent.width; text: p.one ? (p.info ? (p.info.desc || p.info.mime) : "") : "different things"; elide: Text.ElideRight; color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }
            Row {
                visible: (Store.tagged[p.path] || []).length > 0; spacing: 6
                Repeater { model: p.one ? (Store.tagged[p.path] || []) : []
                    Row { required property var modelData; spacing: 4
                        Rectangle { width: 10; height: 10; y: 4; color: Store.tagColor(parent.modelData) }
                        Text { text: parent.modelData; color: Cute.subtext; font { family: Cute.ui; pixelSize: 13 } } } }
            }
        }
    }
    Grid {
        columns: 2; columnSpacing: 18; rowSpacing: 8; width: parent.width
        property int lw: 110
        component K: Text { width: 110; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
        component V: Text { width: 382; color: Cute.text; wrapMode: Text.WrapAnywhere; font { family: Cute.ui; pixelSize: 15 } }
        K { text: "size" }               V { text: p.sizeText + (p.inside ? "\n" + p.inside : "") }
        K { text: "where" }              V { text: p.one ? Store.dir(p.path) : Store.dir(p.paths[0]) }
        K { visible: !!(p.info && p.info.link); text: "points to" }   V { visible: !!(p.info && p.info.link); text: p.info ? p.info.link : "" }
        K { visible: p.one; text: "changed" }  V { visible: p.one; text: p.info ? p.when(p.info.mtime) : "" }
        K { visible: p.one; text: "opened" }   V { visible: p.one; text: p.info ? p.when(p.info.atime) : "" }
        K { visible: p.one && !!(p.info && p.info.birth); text: "made" }   V { visible: p.one && !!(p.info && p.info.birth); text: p.info ? p.when(p.info.birth) : "" }
        K { visible: p.one; text: "owner" }    V { visible: p.one; text: p.info ? p.info.owner + " · group " + p.info.group : "" }
        K { visible: p.one && !p.isDir && p.app !== ""; text: "opens with" }
        Row { visible: p.one && !p.isDir && p.app !== ""; spacing: 10
            Text { text: p.app; color: Cute.text; font { family: Cute.ui; pixelSize: 15 } anchors.verticalCenter: parent.verticalCenter }
            Btn { small: true; text: "change"; onClicked: { let x = p.path; p.close(); p.bw.openWithAsk(x); } } }
    }
    // permissions
    Column {
        visible: p.one && p.info !== null; spacing: 6; width: parent.width
        Text { text: p.info && p.info.mine ? "who may..." : "who may... (it isn't yours, so you can't change this)"; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
        Repeater {
            model: [{ n: "you", s: 6 }, { n: "your group", s: 3 }, { n: "everyone", s: 0 }]
            Row {
                id: prow
                required property var modelData
                spacing: 18
                Text { width: 110; text: prow.modelData.n; color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }
                Repeater {
                    model: [{ t: "read", b: 4 }, { t: "change", b: 2 }, { t: p.isDir ? "go inside" : "run", b: 1 }]
                    Check {
                        required property var modelData
                        property int bitv: modelData.b << prow.modelData.s
                        text: modelData.t; checked: p.bit(bitv); opacity: p.info && p.info.mine ? 1 : 0.5
                        onToggled: v => { p.flip(bitv); checked = Qt.binding(() => p.bit(bitv)); }
                    }
                }
            }
        }
    }
    // checksums
    Column {
        visible: p.one && !p.isDir; spacing: 6; width: parent.width
        Btn { visible: !p.sums; small: true; glyph: 0xF0483; text: p.summing ? "working it out..." : "work out checksums"; on: !p.summing
            onClicked: { p.summing = true; Store.call(["sum", p.path], r => { p.summing = false; if (r.ok) p.sums = r; }); } }
        Repeater {
            model: p.sums ? [["md5", p.sums.md5], ["sha1", p.sums.sha1], ["sha256", p.sums.sha256]] : []
            Row {
                required property var modelData
                spacing: 10
                Text { width: 64; text: parent.modelData[0]; color: Cute.peach; font { family: Cute.font; pixelSize: 13 } anchors.verticalCenter: parent.verticalCenter }
                Text { width: 370; text: parent.modelData[1]; elide: Text.ElideMiddle; color: Cute.text; font { family: Cute.font; pixelSize: 13 } anchors.verticalCenter: parent.verticalCenter }
                Btn { small: true; glyph: 0xF018F; onClicked: { p.bw.copyText(parent.modelData[1]); p.bw.say(parent.modelData[0] + " copied"); } }
            }
        }
    }
    Row { anchors.right: parent.right; spacing: 10; Btn { text: "close"; primary: true; onClicked: p.close() } }
}
