import QtQuick

// Rename many things at once: swap some words, or give them all one name with a number.
Dialog {
    id: b
    property var bw
    property var paths: []
    property bool numbered: false
    property string a1: ""
    property string a2: ""
    property string nm: ""
    property int start: 1
    title: "rename " + paths.length + " things"
    art: "chameleon"
    artBody: Cute.mint
    cardWidth: 600
    function show(list) { paths = list; numbered = false; f1.text = ""; f2.text = ""; f3.text = ""; open = true; Qt.callLater(() => f1.input.forceActiveFocus()); }
    function newName(p, i) {
        let n = Store.base(p), dot = n.lastIndexOf("."), ext = dot > 0 ? n.slice(dot) : "";
        if (numbered) { let w = String(paths.length + start - 1).length, k = String(i + start).padStart(Math.max(2, w), "0"); return (nm || "file") + " " + k + ext; }
        return a1 ? n.split(a1).join(a2) : n;
    }
    readonly property var pairs: paths.map((p, i) => [p, Store.dir(p) + "/" + newName(p, i)])
    readonly property bool clash: { let s = {}; for (let x of pairs) { if (s[x[1]]) return true; s[x[1]] = 1; } return pairs.some(x => x[1].slice(Store.dir(x[1]).length + 1).indexOf("/") >= 0 || Store.base(x[1]) === ""); }
    function ok() { if (clash) return; Store.rename(pairs); close(); }
    Row {
        spacing: 8
        Btn { small: true; text: "swap words"; primary: !b.numbered; onClicked: b.numbered = false }
        Btn { small: true; text: "one name + number"; primary: b.numbered; onClicked: b.numbered = true }
    }
    Row { visible: !b.numbered; spacing: 10; width: parent.width
        Field { id: f1; width: (parent.width - 10) / 2; hint: "find..."; onTextChanged: b.a1 = text; onAccepted: b.ok(); onEscaped: b.close() }
        Field { id: f2; width: (parent.width - 10) / 2; hint: "change to..."; onTextChanged: b.a2 = text; onAccepted: b.ok(); onEscaped: b.close() } }
    Field { id: f3; visible: b.numbered; width: parent.width; hint: "new name, e.g. Holiday"; onTextChanged: b.nm = text; onAccepted: b.ok(); onEscaped: b.close() }
    Column {
        width: parent.width; spacing: 3
        Repeater {
            model: b.pairs.slice(0, 6)
            Row {
                required property var modelData
                spacing: 8
                Text { width: 250; text: Store.base(parent.modelData[0]); elide: Text.ElideMiddle; color: Cute.subtext; font { family: Cute.ui; pixelSize: 14 } }
                Text { text: "→"; color: Cute.peach; font { family: Cute.ui; pixelSize: 14 } }
                Text { width: 250; text: Store.base(parent.modelData[1]); elide: Text.ElideMiddle; color: parent.modelData[0] === parent.modelData[1] ? Cute.subtext : Cute.text; font { family: Cute.ui; pixelSize: 14 } }
            }
        }
        Text { visible: b.pairs.length > 6; text: "...and " + (b.pairs.length - 6) + " more"; color: Cute.subtext; font { family: Cute.ui; pixelSize: 13 } }
    }
    Text { visible: b.clash; text: "two things would get the same name"; color: Cute.warn; font { family: Cute.ui; pixelSize: 14 } }
    Row { anchors.right: parent.right; spacing: 10
        Btn { text: "never mind"; onClicked: b.close() }
        Btn { text: "rename"; primary: true; on: !b.clash; onClicked: b.ok() } }
}
