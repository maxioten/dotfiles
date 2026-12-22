import QtQuick

// What's taking up space: everything in a folder as pixel bars, biggest first. Click a folder's bar to look inside it.
Dialog {
    id: sp
    property var bw
    property string dir: ""
    property var trail: []                 // folders looked into, for "back"
    property var rows: []
    property real total: 0
    property real p: 0
    property bool busy: false
    property int run: 0
    title: "what's taking up space?"
    art: "racc"
    artBody: Cute.peach
    cardWidth: 680
    readonly property var colors: ["#ff8fb1", "#ffc39f", "#fbe5b8", "#a3e6da", "#a6d8ff", "#dcbdff", "#ffc8e6", "#ff8a99"]
    function show(d) { trail = []; open = true; look(d); }
    function look(d) {
        dir = d; rows = []; total = 0; p = 0; busy = true;
        let me = ++run;
        Store.call(["usage", d], r => {
            if (me !== sp.run) return;
            sp.busy = false;
            if (!r.ok) { sp.rows = []; return; }
            sp.total = r.total; sp.rows = r.items.slice(0, 12);
            let rest = r.items.slice(12).reduce((a, x) => a + x.s, 0);
            if (rest > 0) sp.rows = sp.rows.concat([{ p: "", s: rest, d: false, rest: r.items.length - 12 }]);
        }, l => { if (me === sp.run && l.p !== undefined) sp.p = l.p / 100; });
    }
    function into(x) { trail = trail.concat([dir]); look(x.p); }
    function back() { let t = trail.slice(); let d = t.pop(); trail = t; look(d); }
    Text {
        width: parent.width; elide: Text.ElideMiddle
        text: (sp.dir === Store.home ? "Home" : sp.dir.startsWith(Store.home + "/") ? "~" + sp.dir.slice(Store.home.length) : sp.dir) + (sp.busy ? "" : "  ·  " + Store.sizeOf(sp.total) + " in all")
        color: Cute.peach; font { family: Cute.font; pixelSize: 15 }
    }
    Item {                                  // measuring: a little dig bar
        visible: sp.busy; width: parent.width; height: 40
        PixBox { y: 6; width: parent.width; height: 20; radius: 6; color: Cute.mantle; line: Qt.darker(Cute.crust, 1.2) }
        Rectangle { x: 4; y: 10; width: Math.max(0, (parent.width - 8) * sp.p); height: 12; color: Cute.peach }
        Text { y: 28; text: "measuring every tunnel... (big folders take a moment)"; color: Cute.subtext; font { family: Cute.ui; pixelSize: 13 } }
    }
    Text { visible: !sp.busy && !sp.rows.length; text: "nothing here takes up any space"; color: Cute.subtext; font { family: Cute.ui; pixelSize: 15 } }
    Column {
        visible: !sp.busy; width: parent.width; spacing: 6
        Repeater {
            model: sp.rows
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property real frac: sp.total > 0 ? modelData.s / sp.total : 0
                width: parent.width; height: 30
                Text {
                    id: nm; width: parent.width * 0.36; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideMiddle
                    text: row.modelData.rest ? "+ " + row.modelData.rest + " smaller things" : (row.modelData.d ? "▸ " : "") + Store.base(row.modelData.p)
                    color: row.modelData.d ? Cute.text : Cute.subtext; font { family: Cute.ui; pixelSize: 15 }
                }
                PixBox {
                    x: nm.width + 8; y: 4; width: parent.width - nm.width - 8 - 84; height: 22; radius: 6; color: Cute.mantle; line: Qt.darker(Cute.crust, 1.2)
                    Rectangle {
                        x: 4; y: 4; height: parent.height - 8; color: sp.colors[row.index % sp.colors.length]
                        width: Math.max(row.frac > 0 ? 4 : 0, Math.round((parent.width - 8) * row.frac / 4) * 4)
                    }
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: Store.sizeOf(row.modelData.s); color: Cute.text; font { family: Cute.font; pixelSize: 14 }
                }
                MouseArea {
                    anchors.fill: parent; enabled: !!row.modelData.d; cursorShape: Qt.PointingHandCursor
                    onClicked: sp.into(row.modelData)
                }
            }
        }
    }
    Row {
        anchors.right: parent.right; spacing: 10
        Btn { visible: sp.trail.length > 0; text: "back"; glyph: 0xF004D; onClicked: sp.back() }
        Btn { text: "go there"; on: sp.dir !== sp.bw.here; onClicked: { let d = sp.dir; sp.close(); sp.bw.go(d); } }
        Btn { text: "done"; primary: true; onClicked: sp.close() }
    }
}
