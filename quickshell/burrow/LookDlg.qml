import QtQuick
import "Pix.js" as Pix

// A folder's own look: a colour, and a character that lives in it.
Dialog {
    id: l
    property var paths: []
    readonly property var cur: paths.length ? (Store.looks[paths[0]] || { color: "", art: "" }) : { color: "", art: "" }
    readonly property var colors: ["", "#ff8fb1", "#ff8a99", "#ffc39f", "#fbe5b8", "#a3e6da", "#a6d8ff", "#dcbdff", "#c9a7ff", "#f2c6d3", "#bd7f93", "#fff2f6"]
    readonly property var arts: ["", "cat", "bunny", "frog", "ghost", "chick", "owl", "mouse", "penguin", "piggy", "axo", "foxy", "puppy", "whale", "puff", "octo",
                                 "ham", "astro", "hedgehog", "chameleon", "racc", "pigeon", "fishy", "ufo", "baker", "mole"]
    title: paths.length === 1 ? "dress up “" + Store.base(paths[0]) + "”" : "dress up " + paths.length + " folders"
    cardWidth: 600
    function show(list) { paths = list; open = true; }
    function put(k, v) { for (let p of paths) Store.setLook(p, k, v); }
    Text { text: "colour"; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
    Flow {
        width: parent.width; spacing: 8
        Repeater {
            model: l.colors
            Item {
                required property var modelData
                width: 52; height: 46
                readonly property bool on: (l.cur.color || "") === modelData
                PixBox { anchors.fill: parent; radius: 8; visible: parent.on || cm.containsMouse; color: Qt.alpha(Cute.pink, parent.on ? 0.35 : 0.15); line: parent.on ? Cute.pink : "transparent" }
                FileIcon { kind: "folder"; c: 2; anchors.centerIn: parent; tint: parent.modelData || Cute.pink }
                Text { visible: parent.modelData === ""; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 } text: "usual"; color: Cute.subtext; font { family: Cute.ui; pixelSize: 10 } }
                MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: l.put("color", parent.modelData) }
            }
        }
    }
    Text { text: "who lives here"; color: Cute.peach; font { family: Cute.font; pixelSize: 14 } }
    Flow {
        width: parent.width; spacing: 6
        Repeater {
            model: l.arts
            Item {
                required property var modelData
                width: 62; height: 56
                readonly property bool on: (l.cur.art || "") === modelData
                readonly property bool taken: modelData !== "" && !on && Object.keys(Store.looks).some(k => Store.looks[k].art === modelData && l.paths.indexOf(k) < 0)
                PixBox { anchors.fill: parent; radius: 8; visible: parent.on || am.containsMouse; color: Qt.alpha(Cute.pink, parent.on ? 0.35 : 0.15); line: parent.on ? Cute.pink : "transparent" }
                PixSprite { visible: parent.modelData !== ""; anchors.centerIn: parent; art: parent.modelData || "mole"; c: 2; body: l.cur.color || Cute.pink; accent: Cute.accent; opacity: parent.taken ? 0.4 : 1 }
                Text { visible: parent.modelData === ""; anchors.centerIn: parent; text: "nobody"; color: Cute.subtext; font { family: Cute.ui; pixelSize: 12 } }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: l.put("art", parent.modelData) }
            }
        }
    }
    Text { text: "faded ones already live in another folder"; color: Qt.alpha(Cute.subtext, 0.8); font { family: Cute.ui; pixelSize: 12 } }
    Row { anchors.right: parent.right; spacing: 10; Btn { text: "done"; primary: true; onClicked: l.close() } }
}
